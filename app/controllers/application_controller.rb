class ApplicationController < ActionController::Base
  protect_from_forgery with: :null_session

  def redirect_to_back(anchor: '', fallback_location: root_path, notice: '')
    if request.headers['HTTP_REFERER'].blank? || request.headers['HTTP_REFERER'].include?('/new')
      redirect_to fallback_location, notice: notice
    else
      redirect_to request.headers['HTTP_REFERER'] + anchor, notice: notice
    end
  end

  protected

  def default_url_options
    { host: Rails.configuration.x.host.name }
  end
end
