class AdminController < ApplicationController
  layout 'admin'
  before_action :authenticate_adminuser!

  def choose_tenant(&block)
    Apartment::Tenant.switch(@company.subdomain, &block)
  end
end
