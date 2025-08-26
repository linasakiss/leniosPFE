class BackendController < ApplicationController
  include Authentication
  include PermissionsHandler

  layout 'backend'

  before_action :set_tenant_in_slack_notification
  before_action :find_company
  before_action :authenticate_user!, except: %i[service_worker manifest], unless: -> { @current_company.subdomain == 'vr' }
  before_action :set_locale
  before_action :user_roles
  before_action :redirect_locked_company
  before_action :redirect_pending_users, except: %i[update_password notify_admins service_worker manifest]

  access_control do
    allow logged_in
    deny :read_only, only: %i[edit update_logo update_picture create_warehouse_product create_global add_production to_production to_pending update_workorder add_workorder add_demand update_demand duplicate set_to_production set_to_pending set_to_stocked set_to_delivered set_to_archived confirm create update destroy receive update_roles]
  end

  def default_url_options
    { host: "https://#{@current_company&.subdomain}.#{Rails.configuration.x.host.name}" }
  end

  def redirect_pending_users
    return render 'backend/pages/pending_user' if current_user.pending
  end

  def devise_current_user
    @devise_current_user ||= warden.authenticate(scope: :user)
  end

  def current_user
    devise_current_user || User.undeleted_user.first
  end

  def user_roles
    @user_roles ||= current_user&.roles&.pluck(:name)
  end

  def redirect_locked_company
    return render 'backend/pages/locked' if @current_company.locked?
  end
end
