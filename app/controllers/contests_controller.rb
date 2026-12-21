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
    @short_problems = @contest.short_problems.order(:problem_no)
    @long_problems = @contest.long_problems.order(:problem_no)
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

  def summary
    admin
    @scores = Array.new(@contest.max_score + 1, 0)
    @contest.results.includes(user: :roles).each do |entry|
      next if entry.user.global_role?(:veteran) || entry.total_mark.negative?

      @scores[entry.total_mark] += 1
    end
    @count = @scores.sum
    redirect_to contest_path(@contest), notice: 'Tidak ada data' if @count.zero?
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
    if @contest.currently_in_contest?
      @user_contest = UserContest.find_by(contest: @contest, user: current_user)
      redirect_to new_contest_user_contest_path(@contest) if @user_contest.nil?
    elsif @contest.ended? && (can?(:preview, @contest) || @contest.result_released)
      show_results
    end
  end

  private def show_results
    @short_problems = @contest.short_problems.order(:problem_no)
    @long_problems = @contest.long_problems.order(:problem_no)
    results = @contest.results.includes(:long_submissions, user: %i[roles province]).to_a
    @province_ucs = results.select { |uc| uc.user.province_id == current_user.province_id }
    @result = results.find { |uc| uc.user_id == current_user.id }
    @user_contests = results.select { |uc| uc.total_mark >= @contest.bronze_cutoff }
  end

  def index
    @contests = if can?(:create, Contest)
                  Contest.all
                else
                  Contest.where('start_time < ?', Time.zone.now + 3.months)
                end

    @contests = @contests.order(start_time: :desc, id: :desc)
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

  def download_results
    html = render_to_string(template: 'contests/download_results', formats: [:html],
                            locals: { contest: @contest }, layout: false)
    send_data @contest.refresh_results_pdf(html), type: 'application/pdf',
              disposition: 'inline', filename: "hasil-#{@contest.id}.pdf"
  end

  private def contest_params
    params.require(:contest).permit(:name, :start_time, :end_time, :result_time, :feedback_time,
                                    :gold_cutoff, :silver_cutoff, :bronze_cutoff, :book_promo, :timer, :rule)
  end
end
