class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception

  def redirect_to_back(anchor: '', fallback_location: root_path, notice: '')
    if request.headers['HTTP_REFERER'].blank? || request.headers['HTTP_REFERER'].include?('/new')
      redirect_to fallback_location, notice: notice
    else
      redirect_to request.headers['HTTP_REFERER'] + anchor, notice: notice
    end
  end

  protected

  def default_url_options
    if Rails.env.production?
      { host: 'bivision.cloud' }
    elsif Rails.env.staging?
      { host: 'bivision-stage.blockbrains.solutions' }
    elsif Rails.env.development?
      { host: 'bivision.localhost' }
    else
      {}
    end
  end
end
