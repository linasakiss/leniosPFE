class FrontendController < ApplicationController
  include Authentication

  layout 'frontend'
  before_action :set_locale

  http_basic_authenticate_with name: "admin@leanios.com", password: "leaners" if Rails.env.staging?
end
