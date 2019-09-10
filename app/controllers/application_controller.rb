class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception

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
