module Grading
  extend ActiveSupport::Concern
  included do
    rescue_from CanCan::AccessDenied do
      head :forbidden
    end
  end

  private def grade_batch
    @long_problem.with_lock do
      params.require(:marking).each do |id, values|
        submission = @long_problem.long_submissions.find_by(id: id)
        raise CanCan::AccessDenied unless submission

        yield submission, values
      end
    end
  rescue ArgumentError, ActiveRecord::RecordInvalid
    head :unprocessable_entity
  end
end
