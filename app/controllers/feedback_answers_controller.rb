require 'csv'

class FeedbackAnswersController < ApplicationController
  before_action :load_contest
  before_action :require_participant, only: %i[new create]
  before_action :require_organizer, only: %i[index certificates]

  def new
    @feedback_questions = @contest.feedback_questions.order(:id)
    render :new_on_contest
  end

  def create
    answers = params.require(:feedback_answer)
    return head :unprocessable_entity unless answers.is_a?(ActionController::Parameters)

    @contest.with_lock do
      return head :forbidden unless @contest.result_released && !@contest.feedback_closed?

      @user_contest.lock!
      answers.each_pair do |id, answer|
        unless answer.is_a?(String) && id.match?(/\A\d+\z/)
          raise ActionController::BadRequest
        end
        q = @contest.feedback_questions.find(id)
        next if answer.empty?

        @user_contest.feedback_answers.find_or_initialize_by(feedback_question: q).update!(answer: answer)
      end
    end
    redirect_to @contest, notice: 'Feedback berhasil dikirimkan!'
  end

  def index
    questions = @contest.feedback_questions.order(:id).to_a
    rows = @contest.user_contests.includes(:feedback_answers).filter_map do |entry|
      answers = entry.feedback_answers.index_by(&:feedback_question_id)
      questions.map { |q| answers[q.id]&.answer } if answers.any?
    end
    export('Feedback', [questions.map(&:question)] + rows.shuffle)
  end

  def certificates
    rows = @contest.results.includes(:user, :feedback_answers).map do |entry|
      [entry.user.username, entry.total_mark, entry.feedback_answers.size, entry.certificate_sent]
    end
    export('Sertifikat', [['Total pertanyaan feedback', @contest.feedback_questions.count],
                          ['Username', 'Skor', 'Pertanyaan feedback terjawab', 'Sertifikat sudah terkirim?']] + rows)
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
