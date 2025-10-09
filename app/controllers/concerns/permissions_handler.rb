module PermissionsHandler
  extend ActiveSupport::Concern

  included do
    rescue_from Acl9::AccessDenied, with: :render_permission_error

    helper_method :check_admin_permissions!
    helper_method :check_production_permissions!
    helper_method :check_ordering_permissions!
    helper_method :check_supply_permissions!
    helper_method :check_portals_permissions!
    helper_method :check_stock_permissions!
    helper_method :user_has_role_admin?
    helper_method :user_has_role_stock?
    helper_method :user_has_role_production?
    helper_method :user_has_role_production_admin?
    helper_method :user_has_role_orders?
    helper_method :user_has_role_supply?
    helper_method :user_has_role_portals?
    helper_method :user_has_role_quality_admin?
    helper_method :user_has_any_of_admin_roles?
  end

  private

  # Permissions and Roles helpers

  def render_permission_error
    redirect_back(fallback_location: root_path, alert: 'Permission denied!')
  end

  def check_admin_permissions!
    redirect_back(fallback_location: root_path, alert: 'Permission denied! Administrator Role is required') \
      unless user_has_role_admin?
  end

  def check_any_of_admin_permissions!
    redirect_back(fallback_location: root_path, alert: 'Permission denied! Administrator Role is required') \
      unless user_has_any_of_admin_roles?
  end

  def check_production_permissions!
    redirect_back(fallback_location: root_path, alert: 'Permission denied! Administrator or Production Role is required') \
      unless user_has_role_production?
  end

  def check_ordering_permissions!
    redirect_back(fallback_location: root_path, alert: 'Permission denied! Administrator or Orders Role is required') \
      unless user_has_role_orders?
  end

  def check_stock_permissions!
    redirect_back(fallback_location: root_path, alert: 'Permission denied! Administrator or Stock Role is required') \
      unless user_has_role_stock?
  end

  def check_supply_permissions!
    redirect_back(fallback_location: root_path, alert: 'Permission denied! Administrator or Supply Role is required') \
      unless user_has_role_supply?
  end

  def check_portals_permissions!
    redirect_back(fallback_location: root_path, alert: 'Permission denied! Administrator or Portals Role is required') \
      unless user_has_role_portals?
  end

  def user_has_role_admin?
    user_roles.include?(ROLES[0])
  end

  def user_has_any_of_admin_roles?
    user_roles.include?(ROLES[0]) || current_user.roles.pluck(:name).map { |role| true if role.include? '_admin' }.include?(true)
  end

  def user_has_role_stock?
    user_roles.include?(ROLES[0]) || user_roles.include?('stock') || user_roles.include?('stock_admin')
  end

  def user_has_role_stock_admin?
    user_roles.include?(ROLES[0]) || user_roles.include?('stock_admin')
  end

  def user_has_role_production?
    user_roles.include?(ROLES[0]) || user_roles.include?('production') || user_roles.include?('production_admin')
  end

  def user_has_role_production_admin?
    user_roles.include?(ROLES[0]) || user_roles.include?('production_admin')
  end

  def user_has_role_quality_admin?
    user_roles.include?(ROLES[0]) || user_roles.include?('quality_admin')
  end

  def user_has_role_orders?
    user_roles.include?(ROLES[0]) || user_roles.include?('orders') || user_roles.include?('orders_admin')
  end

  def user_has_role_supply?
    user_roles.include?(ROLES[0]) || user_roles.include?('supply')
  end

  def user_has_role_portals?
    user_roles.include?(ROLES[0]) || user_roles.include?('portals')
  end
end
