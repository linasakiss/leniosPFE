class ApiController < ApplicationController
  before_action :set_default_format
  before_action :authenticate!

  private

  def set_default_format
    request.format = :json
  end

  def authenticate!
    authenticate_or_request_with_http_basic do |app_name, access_token|
      app = App.find_by(name: app_name)
      app && app.access_token == access_token
    end
  end
end
