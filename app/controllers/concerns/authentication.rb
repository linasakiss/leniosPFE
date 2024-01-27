module Authentication
  extend ActiveSupport::Concern

  included do
    helper_method :find_company
    helper_method :current_company
    helper_method :wrap_database_management_module
    helper_method :set_locale
  end

  def find_company
    subdomain = request.subdomain.gsub(ENV.fetch('EXCLUDED_SUBDOMAIN', ''), '')
    # @current_company = Company.find_by(subdomain: 'delice')
    @current_company = Company.includes(:subscriptions).find_by(subdomain: subdomain)
  end

  def current_company
    find_company
  end

  def set_locale
    # Remove inappropriate/unnecessary ones
    I18n.locale = current_user&.language&.to_sym ||
                  params[:locale] || # Request parameter
                  session[:locale] || # Current session
                  @current_company&.locale_lang&.to_sym || # Model saved configuration
                  extract_locale_from_accept_language_header || # Language header - browser config
                  I18n.default_locale # Set in your config files, english by super-default
  end

  # TO OPTIMIZE LATER
  def set_front_locale
    # Remove inappropriate/unnecessary ones
    I18n.locale = params[:locale] || # Request parameter
                  session[:locale] || # Current session
                  extract_locale_from_accept_language_header || # Language header - browser config
                  I18n.default_locale # Set in your config files, english by super-default
  end

  # Extract language from request header
  def extract_locale_from_accept_language_header
    return unless request.env['HTTP_ACCEPT_LANGUAGE']

    lg = request.env['HTTP_ACCEPT_LANGUAGE'].scan(/^[a-z]{2}/).first.to_sym
    lg.in?([:en, BIVISION_AVAILABLE_LANGUAGES]) ? lg : nil
  end

  def wrap_database_management_module(&block)
    # ADD management Module for Multi Databases
    my_method(&block)
  end

  # Remove this function once 'wrap_database_management_module' updated to manage
  def my_method
    Rails.loger.info '-----------------------------------------Now the top'
    yield
    Rails.loger.info '-------------------------reached the bottom'
  end

  private

  def set_tenant_in_slack_notification
    request.env['exception_notifier.exception_data'] = { 'Tenant' => request.subdomain.gsub(ENV.fetch('EXCLUDED_SUBDOMAIN', ''), ''), 'Environment' => ENV.fetch('HOST_NAME', '') }
  end
end
