module Frontend
  class PagesController < FrontendController
    def index; end

    def who_are_we; end

    def under_construction
      redirect_to root_path if params[:locale] != 'de'
      # render :layout => false
    end
  end
end
