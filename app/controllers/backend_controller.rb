class BackendController < ApplicationController
  include Devise::Controllers::Helpers
  
  layout 'backend'
  before_action :find_company
  before_action :authenticate_user!

  private

  def find_company
    @current_company = Company.find_by(subdomain: request.subdomain)
  end
end
