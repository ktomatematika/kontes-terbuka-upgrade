# frozen_string_literal: true

class ContestsController < ApplicationController
  load_resource
  authorize_resource
  rescue_from CanCan::AccessDenied do
    head :forbidden
  end

  def admin
    @short_problems = @contest.short_problems.order(:problem_no)
    @long_problems = @contest.long_problems.order(:problem_no)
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
    if @contest.update(contest_params.merge(params.require(:contest).permit(:result_released)))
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

  private def contest_params
    params.require(:contest).permit(:name, :start_time, :end_time, :result_time, :feedback_time,
                                    :gold_cutoff, :silver_cutoff, :bronze_cutoff, :book_promo, :timer, :rule)
  end
end
