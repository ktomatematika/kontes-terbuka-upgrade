class LongProblemsController < ApplicationController
  include ProblemManagement
  load_and_authorize_resource param_method: :problem_params

  private def problem
    @long_problem
  end

  private def problem_params
    allowed = params.require(:long_problem).permit(:problem_no, :statement, :start_time, :end_time,
                                                     :max_score)
    %i[start_time end_time].each do |field|
      allowed[field] = nil if params[:long_problem]["#{field}_is_nil"] == '1'
    end
    allowed
  end
end
