class FrontendController < ApplicationController
  include Authentication

  layout 'frontend'
  before_action :set_locale
end
