module Api
  module V1
    class SwiverController < ApiController
      before_action :validate_swiver_payload

      def receive
        authenticate_or_request_with_http_basic do |api_key, password|
          @current_app = App.find_by(api_key: api_key)
          @current_app && @current_app.encrypted_password == password
        end

        case params[:type]
        when 'document.order.status.valid'
          sync_order_to_leanios
        when 'document.supplierdeliverynote.status.received'
          sync_supplierdeliverynote_to_leanios
        when 'document.deliverynote.status.delivered'
          sync_deliverynote_to_leanios
        else
          return render json: { error: "Unsupported event type: #{params[:type]}" }, status: :unprocessable_entity
        end
        render json: { message: "Processed event #{params[:type]}" }, status: :ok
      end

      private

      def sync_order_to_leanios
        company_subdomain = Apartment::Tenant.current
        user_id = @current_app.user_id
        Integrations::Swiver::Flows::SyncOrderToLeanios
          .new(company_subdomain, user_id)
          .sync_from_swiver(params[:objectId])
      end

      def sync_supplierdeliverynote_to_leanios
        company_subdomain = Apartment::Tenant.current
        user_id = @current_app.user_id
        Integrations::Swiver::Flows::SyncSupplierdeliverynoteToLeanios
          .new(company_subdomain, user_id)
          .sync_supplierdeliverynote_from_swiver(params[:objectId])
      end

      def sync_deliverynote_to_leanios
        company_subdomain = Apartment::Tenant.current
        user_id = @current_app.user_id
        Integrations::Swiver::Flows::SyncDeliverynoteToLeanios
          .new(company_subdomain, user_id)
          .sync_deliverynote_from_swiver(params[:objectId])
      end

      def swiver_integration
        @swiver_integration ||= Swiver.active&.first
      end

      def validate_swiver_payload
        required_params = %i[id type object entity objectId createdAt integration]
        missing_params = required_params.select { |p| params[p].blank? }

        return unless missing_params.any?

        render json: { error: "Missing required parameters: #{missing_params.join(', ')}" },
               status: :unprocessable_entity
      end
    end
  end
end
