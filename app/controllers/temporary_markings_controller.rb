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
      tm = submission.temporary_markings.find_or_initialize_by(user: current_user)
      tm.mark = LongSubmission.text_to_score(val[:mark]) if val[:mark].present?
      tm.tags = val[:tags] if val[:tags].present?
      tm.save!
    end
    return if performed?
    redirect_to long_problem_temporary_markings_path(
      long_problem_id: @long_problem.id
    ), notice: 'Nilai berhasil diupdate!'
  end
end
