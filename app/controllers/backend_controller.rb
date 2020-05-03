class BackendController < ApplicationController
  include Authentication
  include PermissionsHandler

  layout 'backend'
  
  before_action :find_company
  before_action :authenticate_user!
  before_action :set_locale
  before_action :redirect_pending_users, except: [:update_password]

  def default_url_options
    if Rails.env.production?
      { host: "https://#{@current_company.subdomain}.#{Rails.configuration.x.host.name}" }
    else
      {}
    end
  end

  def redirect_pending_users
    return render 'backend/pages/pending_user' if current_user.pending 
  end
end
