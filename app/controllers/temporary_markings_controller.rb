# frozen_string_literal: true

class TemporaryMarkingsController < ApplicationController
  # KTOM REVIEW 3.5.4 | Save provisional marks
  rescue_from CanCan::AccessDenied do
    head :forbidden
  end

  load_resource :long_problem
  before_action { authorize! :mark, @long_problem }

  def new_on_long_problem
    @contest = @long_problem.contest
    @long_submissions = @long_problem.long_submissions.order(:user_contest_id)
    @markers = User.with_role(:marker, @long_problem)
                   .where.not(id: current_user.id)
  end

  def modify_on_long_problem
    # KTOM REVIEW 3.5.4
    @long_problem.with_lock do
      params.require(:marking).each do |id, val|
        submission = @long_problem.long_submissions.find_by(id: id)
        raise CanCan::AccessDenied unless submission

        mark = val[:mark].to_s
        tags = val[:tags].to_s

        # KTOM REVIEW 3.5.4
        update_hash = { mark: mark.present? ? LongSubmission.text_to_score(mark) : nil, tags: tags }
        update_hash.delete(:mark) if mark.empty?
        update_hash.delete(:tags) if tags.empty?

        TemporaryMarking.find_or_initialize_by(long_submission_id: submission.id,
                                               user: current_user)
                        .update!(update_hash)
      end
    end
    redirect_to long_problem_temporary_markings_path(
      long_problem_id: @long_problem.id
    ), notice: 'Nilai berhasil diupdate!'
  # KTOM REVIEW 3.5.4
  rescue ArgumentError, ActiveRecord::RecordInvalid
    head :unprocessable_entity
  end
end
