module PermissionsHandler
  extend ActiveSupport::Concern

  included do
    helper_method :check_admin_permissions!
    helper_method :check_production_permissions!
    helper_method :check_ordering_permissions!
    helper_method :user_has_role_admin?
    helper_method :user_has_role_production?
    helper_method :user_has_role_orders?
  end

  private

  # Permissions and Roles helpers

  def check_admin_permissions!
    redirect_back(fallback_location: root_path, alert: 'Permission denied! Administrator Role is required') \
      unless user_has_role_admin?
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

  def user_has_role_admin?
    current_user.has_role?(ROLES[0])
  end

  def user_has_role_production?
    current_user.has_role?(ROLES[0]) || current_user.has_role?(:production) || current_user.has_role?(:production_admin)
  end

  def user_has_role_orders?
    current_user.has_role?(ROLES[0]) || current_user.has_role?(:orders) || current_user.has_role?(:orders_admin)
  end
end
