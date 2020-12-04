class FrontendController < ApplicationController
  include Authentication

  layout 'frontend'
  before_action :set_locale, :redirect_german

  private 

  def redirect_german
    # remove this when DE is ready
    return redirect_to under_construction_path if (params[:locale] == 'de' && !(request.original_fullpath.split('/').include? 'under_construction'))
  end
end
