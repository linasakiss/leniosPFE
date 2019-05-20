class BackendController < ApplicationController
  include Authentication
  layout 'backend'
  before_action :find_company
  before_action :authenticate_user!


  def default_url_options
    if Rails.env.production?
      { host: "https://#{@current_company.subdomain}.bivision.cloud" }
    else
      {}
    end
  end
end
