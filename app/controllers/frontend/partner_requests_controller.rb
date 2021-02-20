module Frontend
  class PartnerRequestsController < FrontendController
    def new
      @partner_request = PartnerRequest.new
      @company_types = CompanyType.all
    end

    def create
      @partner_request = PartnerRequest.new(partner_request_params)

      respond_to do |format|
        if verify_recaptcha(model: @partner_request) && @partner_request.save 
          format.html { redirect_to root_path, notice: t('.notice') }
        else
          format.html { render :new }
          format.json { render json: @partner_request.errors, status: :unprocessable_entity }
        end
      end
    end

    private

    def partner_request_params
      params.require(:partner_request).permit(:full_name, :company, :email, :telephone, :status, :company_type_id)
    end
  end
end
