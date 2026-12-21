module ProblemManagement
  extend ActiveSupport::Concern
  included do
    rescue_from CanCan::AccessDenied do
      head :forbidden
    end
  end

  def create
    problem.contest = Contest.find(params[:contest_id])
    if problem.save
      redirect_to admin_contest_path(problem.contest), notice: 'Soal terbuat!'
    else
      redirect_to admin_contest_path(problem.contest), alert: problem.errors.full_messages.join(', ')
    end
  end

  def edit; end

  def update
    if problem.update(problem_params)
      redirect_to admin_contest_path(problem.contest), notice: 'Soal terubah!'
    else
      render 'edit', status: :unprocessable_entity
    end
  end

  def destroy
    contest = problem.contest
    problem.destroy!
    redirect_to admin_contest_path(contest), notice: 'Soal hancur!'
  end
end
