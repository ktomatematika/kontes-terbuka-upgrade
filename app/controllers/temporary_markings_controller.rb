# frozen_string_literal: true

class TemporaryMarkingsController < ApplicationController
  include Grading
  load_resource :long_problem
  before_action { authorize! :mark, @long_problem }

  def new_on_long_problem
    @contest = @long_problem.contest
    @long_submissions = @long_problem.long_submissions.order(:user_contest_id)
    @markers = User.with_role(:marker, @long_problem)
                   .where.not(id: current_user.id)
  end

  def modify_on_long_problem
    grade_batch do |submission, val|
      mark = val[:mark].to_s
      tags = val[:tags].to_s

      update_hash = { mark: mark.present? ? LongSubmission.text_to_score(mark) : nil, tags: tags }
      update_hash.delete(:mark) if mark.empty?
      update_hash.delete(:tags) if tags.empty?

      TemporaryMarking.find_or_initialize_by(long_submission_id: submission.id,
                                             user: current_user)
                      .update!(update_hash)
    end
    return if performed?
    redirect_to long_problem_temporary_markings_path(
      long_problem_id: @long_problem.id
    ), notice: 'Nilai berhasil diupdate!'
  end
end
