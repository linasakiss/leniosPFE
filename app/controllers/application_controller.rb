class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception

  def default_url_options
    if Rails.env.production?
      { host: 'bivision.cloud' }
    elsif Rails.env.staging?
      { host: 'bivision-stage.blockbrains.solutions/' }
    else
      {}
    end
  end
end
