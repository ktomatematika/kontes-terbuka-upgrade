# frozen_string_literal: true

class RolesController < ApplicationController
  include AdminChanges
  before_action -> { authorize! :manage, Role }

  rescue_from CanCan::AccessDenied do
    audit_change(action_name, nil, 'denied')
    head :forbidden
  end

  def manage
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
    else
      redirect_to roles_path, alert: 'Perubahan role gagal. Periksa user dan persyaratan role.'
    end
  end
end
