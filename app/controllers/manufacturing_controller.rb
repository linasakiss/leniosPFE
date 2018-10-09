class ManufacturingController < ApplicationController
  include Devise::Controllers::Helpers

  layout 'backend'
  before_action :find_company
  before_action :authenticate_user!
  before_action :check_company_type

  def default_url_options
    if Rails.env.production?
      { host: "#{@current_company.subdomain}.bivision.cloud" }
    else
      {}
    end
  end

  private

  def check_company_type
    redirect_to root_path unless @current_company.company_type.manufacturing
  end

  def find_company
    @current_company = Company.find_by(subdomain: request.subdomain)
  end
end
