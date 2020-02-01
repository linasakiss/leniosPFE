module Authentication
  extend ActiveSupport::Concern

  included do
    helper_method :find_company
    helper_method :wrap_database_management_module
    helper_method :set_locale
  end

  def find_company
    return @current_company = Company.find_by(subdomain: request.subdomain.gsub('.bivision-stage', '')) if Rails.env.staging?

    @current_company = Company.find_by(subdomain: request.subdomain)
  end

  def set_locale
    # Remove inappropriate/unnecessary ones
    I18n.locale = params[:locale] || # Request parameter
                  session[:locale] || # Current session
                  (@current_company&.locale_lang&.to_sym if user_signed_in?) || # Model saved configuration
                  extract_locale_from_accept_language_header || # Language header - browser config
                  I18n.default_locale # Set in your config files, english by super-default
  end

  # Extract language from request header
  def extract_locale_from_accept_language_header
    return unless request.env['HTTP_ACCEPT_LANGUAGE']

    lg = request.env['HTTP_ACCEPT_LANGUAGE'].scan(/^[a-z]{2}/).first.to_sym
    lg.in?([:en, BIVISION_AVAILABLE_LANGUAGES]) ? lg : nil
  end

  def wrap_database_management_module
    # ADD management Module for Multi Databases
    my_method do
      yield
    end
  end

  # Remove this function once 'wrap_database_management_module' updated to manage
  def my_method
    Rails.loger.info '-----------------------------------------Now the top'
    yield
    Rails.loger.info '-------------------------reached the bottom'
  end
end
