class BackendController < ApplicationController
  include Authentication
  include PermissionsHandler

  layout 'backend'

  before_action :set_tenant_in_slack_notification
  before_action :find_company
  before_action :authenticate_user!, except: %i[service_worker manifest]
  before_action :set_locale
  before_action :redirect_pending_users, except: %i[update_password notify_admins service_worker manifest]

  def default_url_options
    { host: "https://#{@current_company.subdomain}.#{Rails.configuration.x.host.name}" }
  end

  def redirect_pending_users
    return render 'backend/pages/pending_user' if current_user.pending
  end

  private

  def set_tenant_in_slack_notification
    request.env['exception_notifier.exception_data'] = { 'Tenant' => request.subdomain.gsub(ENV.fetch('EXCLUDED_SUBDOMAIN', ''), '') }
  end

  def choose_delice
    Apartment::Tenant.switch!('delice')
  end
end
