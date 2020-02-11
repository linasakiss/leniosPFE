class BackendController < ApplicationController
  include Authentication
  include PermissionsHandler

  layout 'backend'
  before_action :find_company
  before_action :authenticate_user!
  before_action :set_locale

  def default_url_options
    if Rails.env.production?
      { host: "https://#{@current_company.subdomain}.bivision.cloud" }
    else
      {}
    end
  end
  
  def optimize_logo(image, width)
    mini_image = MiniMagick::Image.new(image.tempfile.path)
    ratio = mini_image.width.to_f / width.to_f
    mini_image.resize "#{width}x#{mini_image.height / ratio}!"
  end
end
