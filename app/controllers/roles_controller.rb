# frozen_string_literal: true

class RolesController < ApplicationController
  # KTOM REVIEW 3.3.2 | Separate global and problem roles
  include AdminChanges
  before_action -> { authorize! :manage, Role }, only: %i[create destroy manage]
  before_action -> { authorize! action_name.to_sym, Role }, only: %i[assign_markers create_marker remove_marker]

  def assign_markers
    @contest = Contest.find params[:id]
    @long_problems = @contest.long_problems.order(:problem_no)
  end

  def create_marker
    @long_problem = LongProblem.find params[:id]
    @contest = @long_problem.contest

    # KTOM REVIEW 3.3.2
    user = User.find_by(username: params[:username], enabled: true, verification: nil)
    unless user&.global_role?(:panitia)
      flash[:alert] = 'User tidak ditemukan!'
    else
      @long_problem.with_lock { user.add_role(:marker, @long_problem) unless user.has_role?(:marker, @long_problem) }
      flash[:notice] = 'Korektor berhasil ditambahkan!'
    end

    # KTOM REVIEW 3.3.2
    Ajat.info "marker_created|lp_id:#{@long_problem.id}|" \
    "uid:#{user&.id}"
    redirect_to marker_contest_path(@contest)
  end

  def remove_marker
    @long_problem = LongProblem.find params[:id]
    @contest = @long_problem.contest

    User.find(params[:user_id]).remove_role :marker, @long_problem
    # KTOM REVIEW 3.3.2
    Ajat.info "marker_removed|lp_id:#{@long_problem.id}|" \
    "uid:#{params[:user_id]}"
    redirect_to marker_contest_path(@contest),
                notice: 'Korektor berhasil dibuang!'
  end

  # KTOM REVIEW 3.3.2
  rescue_from CanCan::AccessDenied do
    audit_change(action_name, nil, 'denied')
    head :forbidden
  end

  def manage
    # KTOM REVIEW 3.3.2
    @roles = Role.global.where(name: Role::GLOBAL_NAMES).includes(:users).group_by(&:name)
    @role_names = Role::GLOBAL_NAMES.sort_by { |name| [@roles.fetch(name, []).sum { |r| r.users.size }, name] }
  end

  def create
    name = params[:role_name]
    username = params[:username]
    changed = as_admin do
      next false unless Role::GLOBAL_NAMES.include?(name) && username.is_a?(String)

      @target = User.lock.find_by(username: username.downcase)
      next false unless @target&.enabled? && @target.verification.nil?
      next false if @target.global_role?(name)
      next false if Role.admins.include?(name) && !@target.global_role?(:panitia)

      @target.add_role(name)
    end
    finish_change(changed, 'Role berhasil ditambahkan!')
  end

  def destroy
    # KTOM REVIEW 3.3.2
    changed = as_admin do
      next false unless [params[:id], params[:user_id]].all? { |v| v.is_a?(String) && /\A[1-9]\d*\z/.match?(v) }

      @target = User.lock.find_by(id: params[:user_id])
      next false unless @target

      role = @target.roles.global.find_by(id: params[:id], name: Role::GLOBAL_NAMES)
      next false unless role
      next false if role.name == 'panitia' && @target.roles.global.exists?(name: Role.admins)
      next false if role.name == 'admin' && !another_admin?

      @target.roles.delete(role)
    end
    finish_change(changed, 'Role berhasil dibuang!')
  end

  # KTOM REVIEW 3.3.2
  private

  def another_admin?
    active = User.where(enabled: true, verification: nil).where.not(id: @target.id)
    %w[panitia admin].each do |name|
      active = active.where(id: User.joins(:roles).merge(Role.global.where(name: name)).select(:id))
    end
    active.lock.first.present?
  end

  def finish_change(changed, message)
    audit_change(action_name, @target, changed ? 'success' : 'rejected')
    if changed
      redirect_to roles_path, notice: message
    elsif action_name == 'create'
      redirect_to roles_path, alert: 'Role gagal ditambahkan!'
    else
      redirect_to roles_path, alert: 'Perubahan role gagal. Periksa user dan persyaratan role.'
    end
  end
end
