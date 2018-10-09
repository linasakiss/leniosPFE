class BackendController < ApplicationController
  layout 'backend'
  before_action :find_company
  before_action :authenticate_user!
  before_action :set_features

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

  def set_features
    if @current_company.subdomain == 'papadam'
      @feature_commandes = 1
      @feature_caisse = 0
      @feature_stock = 1
      @feature_production = 0
    end
    if @current_company.subdomain == 'dummy'
      @feature_commandes = 1
      @feature_caisse = 1
      @feature_stock = 1
      @feature_production = 1
    end
    if @current_company.subdomain == 'bepack'
      @feature_commandes = 1
      @feature_caisse = 1
      @feature_stock = 1
      @feature_production = 1
    end
  end
end
