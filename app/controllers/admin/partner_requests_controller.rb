module Admin
  class PartnerRequestsController < AdminController
    before_action :set_partner_request, only: [:update]

    def index
      @partner_requests = PartnerRequest.all.order(id: :desc)
    end

    def update
      respond_to do |format|
        if @partner_request.update(partner_request_params)
          format.html { redirect_to(admin_partner_requests_path, notice: 'La demande a été mise à jours avec succés') }
        else
          format.html { render action: 'edit' }
        end

        format.json { respond_with_bip(@partner_request) }
      end
    end

    private

    def partner_request_params
      params.require(:partner_request).permit(:full_name, :company, :email, :telephone, :status, :company_type_id)
    end

    def set_partner_request
      @partner_request = PartnerRequest.find params[:id]
    end
  end
end
