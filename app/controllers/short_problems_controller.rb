class ShortProblemsController < ApplicationController
  include ProblemManagement
  load_and_authorize_resource param_method: :problem_params

  private def problem
    @short_problem
  end

  private def problem_params
    allowed = params.require(:short_problem).permit(:problem_no, :statement, :start_time, :end_time,
                                                     :answer, :correct_score, :wrong_score, :empty_score)
    %i[start_time end_time].each do |field|
      allowed[field] = nil if params[:short_problem]["#{field}_is_nil"] == '1'
    end
    allowed
  end
end
