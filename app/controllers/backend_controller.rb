class BackendController < ApplicationController
  layout 'backend'
  before_action :find_company
  before_action :authenticate_user!
  include Authentication

  def default_url_options
    if Rails.env.production?
      { host: "#{@current_company.subdomain}.bivision.cloud" }
    else
      {}
    end
  end
end
