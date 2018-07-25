class BackendController < ApplicationController
  layout 'backend'
  before_action :authenticate_user!
  before_action :find_company

  private

  def find_company
    @current_company = Company.find_by(subdomain: request.subdomain)
  end
end
