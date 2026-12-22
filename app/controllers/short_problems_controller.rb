# frozen_string_literal: true

class ShortProblemsController < ApplicationController
  load_and_authorize_resource

  rescue_from ActiveRecord::RecordInvalid do |error|
    redirect_to admin_contest_path(@contest), alert: error.record.errors.full_messages.join(', ')
  end

  rescue_from CanCan::AccessDenied do
    head :forbidden
  end

  before_action :load_contest, except: :create

  def create
    @contest = Contest.find(params[:contest_id])
    @short_problem.contest = @contest
    @short_problem.save!
    redirect_to admin_contest_path(@contest), notice: 'Short Problem terbuat!'
  end

  def edit; end

  def update
    if @short_problem.update(short_problem_params)
      redirect_to admin_contest_path(@contest), notice: 'Short Problem terubah!'
    else
      render 'edit', status: :unprocessable_entity
    end
  end

  def destroy
    @short_problem.destroy
    Ajat.info "short_prob_destroyed|contest:#{params[:contest_id]}|" \
    "id:#{params[:id]}"
    redirect_to admin_contest_path(@contest), notice: 'Short Problem hancur!'
  end

  private def short_problem_params
    allowed = params.require(:short_problem).permit(:problem_no, :statement, :start_time, :end_time,
                                                     :answer, :correct_score, :wrong_score, :empty_score)
    %i[start_time end_time].each do |field|
      allowed[field] = nil if params[:short_problem]["#{field}_is_nil"] == '1'
    end
    allowed
  end

  private def load_contest
    @contest = @short_problem.contest
  end
end
