class BepackController < ApplicationController
  layout 'backend'

  before_action :find_company
  before_action :authenticate_user!
  before_action :verify_company

  def default_url_options
    if Rails.env.production?
      { host: "#{@current_company.subdomain}.bivision.cloud" }
    else
      {}
    end
  end

  private

  def find_company
    @current_company = Company.find_by(subdomain: request.subdomain)
  end

  def verify_company
    redirect_to root_path, alert: "Vous n'etes pas autorisé a visiter cette page" unless @current_company.subdomain == 'bepack'
  end
end
