class ManufacturingController < ApplicationController
  include Devise::Controllers::Helpers
  include Authentication

  layout 'backend'
  before_action :find_company
  before_action :authenticate_user!
  before_action :check_company_type
  before_action :set_locale

  def default_url_options
    if Rails.env.production?
      { host: "https://#{@current_company.subdomain}.bivision.cloud" }
    else
      {}
    end
  end

  private

  def check_company_type
    redirect_to root_path unless @current_company.company_type.manufacturing
  end
end
