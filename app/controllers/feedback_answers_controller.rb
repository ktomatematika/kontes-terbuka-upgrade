# frozen_string_literal: true

require 'csv'

class FeedbackAnswersController < ApplicationController
  before_action :load_contest
  before_action :require_participant, only: %i[new_on_contest create_on_contest]
  before_action :require_organizer, only: %i[download_on_contest certificates]

  def new_on_contest
    @feedback_questions = @contest.feedback_questions.order(:id)
  end

  def create_on_contest
    uc = @user_contest
    answers = feedback_params
    return head :unprocessable_entity unless answers.is_a?(ActionController::Parameters)

    @contest.with_lock do
      return head :forbidden unless @contest.result_released && !@contest.feedback_closed?

      uc.lock!
      answers.each_pair do |qn_id, answer|
        unless answer.is_a?(String) && qn_id.match?(/\A\d+\z/)
          raise ActionController::BadRequest
        end
        q = @contest.feedback_questions.find(qn_id)
        next if answer.empty?

        fa = FeedbackAnswer.find_or_initialize_by(feedback_question_id: q.id, user_contest: uc)
        fa.update!(answer: answer)
      end
    end
    redirect_to @contest, notice: 'Feedback berhasil dikirimkan!'
  end

  def download_on_contest
    @feedback_questions = @contest.feedback_questions.order(:id)
    @feedback_matrix = @contest.feedback_answers_matrix
    export('Feedback', [@feedback_questions.map(&:question)] + @feedback_matrix.shuffle)
  end

  def certificates
    rows = @contest.results.includes(:user, :feedback_answers).map do |entry|
      [entry.user.username, entry.total_mark, entry.feedback_answers.size, entry.certificate_sent]
    end
    export('Sertifikat', [['Total pertanyaan feedback', @contest.feedback_questions.count],
                          ['Username', 'Skor', 'Pertanyaan feedback terjawab', 'Sertifikat sudah terkirim?']] + rows)
  end

  private def feedback_params
    params.require(:feedback_answer)
  end

  private

  def load_contest
    @contest = Contest.find(params[:contest_id])
  end

  def require_participant
    return head :forbidden if masq_username

    @user_contest = current_user.user_contests.find_by(contest: @contest)
    head :forbidden unless @user_contest && @contest.result_released && !@contest.feedback_closed?
  end

  def require_organizer
    head :forbidden unless can?(:admin, @contest)
  end

  def export(name, rows)
    data = CSV.generate do |csv|
      rows.each do |row|
        csv << row.map { |v| v.is_a?(String) && v.match?(/\A[[:space:]]*[=+@-]/) ? "'#{v}" : v }
      end
    end
    Ajat.info "export|type:#{name}|contest_id:#{@contest.id}|user_id:#{current_user.id}"
    send_data data, filename: "#{name} #{@contest}.csv", type: 'text/csv'
  end
end
