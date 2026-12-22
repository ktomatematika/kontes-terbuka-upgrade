# frozen_string_literal: true

class ContestsController < ApplicationController
  before_action only: %i[clear_short clear_long] do
    @contest = Contest.find(params[:contest_id])
  end
  load_resource
  authorize_resource except: :update
  rescue_from PrivateFiles::Invalid, ActiveRecord::RecordInvalid do
    head :unprocessable_entity
  end
  rescue_from Errno::ENOENT, ActionController::MissingFile do
    head :not_found
  end
  rescue_from CanCan::AccessDenied do
    head :forbidden
  end

  def admin
    grab_problems
    @feedback_questions = @contest.feedback_questions
    Ajat.info "admin|uid:#{current_user.id}|uname:#{current_user}|" \
    "contest_id:#{params[:contest_id]}"
  end

  def new; end

  def create
    if @contest.save
      Ajat.info "contest_created|id:#{@contest.id}"
      redirect_to contest_path(@contest), notice: "#{@contest} berhasil dibuat!"
    else
      Ajat.warn "contest_created_fail|#{@contest.errors.full_messages}"
      flash.now[:alert] = 'Kontes gagal dibuat!'
      render 'new', status: :unprocessable_entity
    end
  end

  def show
    grab_problems

    if @contest.currently_in_contest?
      @user_contest = UserContest.find_by(contest: @contest, user: current_user)
      @short_problems = @short_problems.in_time
      @long_problems = @long_problems.in_time
      redirect_to new_contest_user_contest_path(@contest) if @user_contest.nil?
    elsif @contest.ended? && (can?(:preview, @contest) || @contest.result_released)
      show_results
    end

    grab_submissions if @user_contest
  end

  def index
    @contests = if can?(:create, Contest)
                  Contest.all
                else
                  Contest.where('start_time < ?', Time.zone.now + 3.months)
                end

    %w[short_problems long_problems user_contests].each do |table|
      subquery = Contest.count_sql(table)
      @contests = @contests.joins("LEFT OUTER JOIN (#{subquery}) #{table} " \
                                  "ON contests.id = #{table}.id")
    end
    @contests = @contests.select('contests.*, ' \
                                 'short_problems.short_problems_count, ' \
                                 'long_problems.long_problems_count, ' \
                                 'user_contests.user_contests_count')
                         .order(start_time: :desc)
                         .paginate(page: params[:offset], per_page: 10)
  end

  def update
    admin = can?(:update, @contest)
    authorize! :update_marking_scheme, @contest unless admin
    fields = params.require(:contest)
    saved = @contest.with_lock do
      if admin
        @contest.assign_attributes(contest_params.merge(fields.permit(:result_released)))
        next false unless @contest.save
        @contest.store_file(:problem_pdf, fields[:problem_pdf], %w[application/pdf]) if fields[:problem_pdf]
      elsif fields.keys != ['marking_scheme']
        raise CanCan::AccessDenied
      end
      @contest.store_file(:marking_scheme, fields[:marking_scheme], %w[application/pdf]) if fields[:marking_scheme]
      true
    end
    if saved
      Ajat.info "contest_updated|id:#{@contest.id}"
      flash[:notice] = "#{@contest} berhasil diubah."
    else
      Ajat.warn "contest_update_fail|#{@contest.errors.full_messages}"
      flash[:alert] = "#{@contest} gagal diubah! " +
                      @contest.errors.full_messages.join('; ')
    end
    redirect_to contest_path(@contest)
  end

  def destroy
    @contest.destroy
    Ajat.warn "contest_destroyed|#{@contest}"
    redirect_to contests_path, notice: 'Kontes berhasil dihilangkan!'
  end

  def download_problem_pdf
    return head :not_found unless @contest.file_path(:problem_pdf)&.file?

    send_file @contest.file_path(:problem_pdf).to_s, type: 'application/pdf'
  end

  def download_marking_scheme
    return head :not_found unless @contest.file_path(:marking_scheme)&.file?

    send_file @contest.file_path(:marking_scheme).to_s, type: 'application/pdf'
  end

  def download_reports
    send_data @contest.compress_reports, filename: "laporan-#{@contest.id}.zip", type: 'application/zip'
  end

  def read_problems
    reader = TexReader.new(@contest, params[:answers].to_s.split(','), params[:problem_tex])
    reader.run(compile_only: params[:compile_only] == '1')
    redirect_to admin_contest_path(@contest), notice: 'TeX berhasil dibaca!'
  end

  def summary
    @scores = @contest.array_of_scores
    @count = @scores.sum
    redirect_to contest_path(@contest), notice: 'Tidak ada data' if @count.zero?

    grab_problems
  end

  def download_results
    html = render_to_string(template: 'contests/download_results', formats: [:html],
                            locals: { contest: @contest }, layout: false)
    send_data @contest.refresh_results_pdf(html), type: 'application/pdf',
              disposition: 'inline', filename: "hasil-#{@contest.id}.pdf"
  end

  def refresh
    return head :conflict unless @contest.result_released?

    ContestJob.enqueue(@contest, 'refresh')
    redirect_to admin_contest_path(@contest), notice: 'Pembaruan dijadwalkan.'
  end

  def send_certificates
    return head :conflict unless @contest.result_released? && @contest.feedback_closed?

    ContestJob.enqueue(@contest, 'certificates')
    redirect_to admin_contest_path(@contest), notice: 'Sertifikat dijadwalkan.'
  end

  def clear_short
    clear_problems(@contest.short_problems)
  end

  def clear_long
    clear_problems(@contest.long_problems)
  end

  private def clear_problems(problems)
    @contest.with_lock do
      return head :conflict if @contest.started? || @contest.user_contests.exists?

      problems.destroy_all
    end
    Ajat.info "problems_removed|contest:#{@contest.id}|actor:#{current_user.id}|kind:#{action_name}"
    redirect_to admin_contest_path(@contest)
  end

  private def show_results
    @user_contests = @contest.results.includes(user: :roles)
    @province_ucs = @user_contests.joins(:user).where('users.province_id' =>
                                                     current_user.province_id)
    @user_contest = @user_contests.find_by('user_contests.user_id' =>
                                           current_user.id)

    # Keep medalists only
    @user_contests = @user_contests.includes(user: :province)
                                   .where('user_contests.total_mark >= ?', @contest.bronze_cutoff)
  end

  private def contest_params
    params.require(:contest).permit(:name, :start_time, :end_time, :result_time, :feedback_time,
                                    :gold_cutoff, :silver_cutoff, :bronze_cutoff, :book_promo, :timer, :rule)
  end

  private def grab_problems
    @short_problems = @contest.short_problems.order('problem_no')
    @long_problems = @contest.long_problems.order('problem_no')
    @no_short_probs = @short_problems.empty?
  end

  private def grab_submissions
    @short_submissions = @user_contest.short_submissions
    @long_submissions = @user_contest.long_submissions
  end
end
