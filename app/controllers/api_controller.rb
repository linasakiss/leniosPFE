class ApiController < ApplicationController
  include Authentication

  skip_before_action :verify_authenticity_token
  before_action :set_tenant_in_slack_notification
  before_action :find_company
  before_action :set_default_format
  before_action :authenticate!

  def ping
    render json: true
  end

  private

  def set_default_format
    request.format = :json
  end

  def authenticate!
    authenticate_or_request_with_http_basic do |api_key, password|
      @current_app = App.find_by(api_key: api_key)
      @current_app && @current_app.encrypted_password == password
    end
  end
end
