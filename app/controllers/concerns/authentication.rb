module Authentication
  extend ActiveSupport::Concern

  included do
    helper_method :find_company
    helper_method :wrap_database_management_module
  end

  def find_company
    return @current_company = Company.find_by(subdomain: request.subdomain.gsub('.bivision-stage', '')) if Rails.env.staging?
    @current_company = Company.find_by(subdomain: request.subdomain)
  end

  def wrap_database_management_module
    # ADD management Module for Multi Databases
    my_method do
      yield
    end
  end

   # Remove this function once 'wrap_database_management_module' updated to manage
  def my_method
    puts "-----------------------------------------Now the top"
    yield
    puts "-------------------------reached the bottom"
  end
end
