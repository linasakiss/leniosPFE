class BackendController < ApplicationController
  include Authentication
  include PermissionsHandler

  layout 'backend'
  
  before_action :find_company
  before_action :authenticate_user!
  before_action :set_locale

  def default_url_options
    if Rails.env.production?
      { host: "https://#{@current_company.subdomain}.#{Rails.configuration.x.host.name}" }
    else
      {}
    end
  end
end
