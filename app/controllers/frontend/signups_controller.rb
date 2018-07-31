module Frontend
  class SignupsController < FrontendController
    def new
      @draft_company = DraftCompany.new
    end

    def create_draft

    end
  end
end
