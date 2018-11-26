module Authentication
  extend ActiveSupport::Concern

  included do
    helper_method :find_company
  end

  def find_company
    return @current_company = Company.find_by(subdomain: request.subdomain.gsub('.bivision-stage', '')) if Rails.env.staging?
    @current_company = Company.find_by(subdomain: request.subdomain)
  end
end
