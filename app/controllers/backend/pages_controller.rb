module Backend
  class PagesController < BackendController
    def index
      redirect_to bepack_dashboard_path if @current_company.subdomain == 'bepack'
    end
  end
end
