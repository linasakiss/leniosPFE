class AdminController < ApplicationController
  layout 'admin'
  before_action :authenticate_adminuser!

  def choose_tenant
    Apartment::Tenant.switch(@company.subdomain) do
      yield
    end
  end
end
