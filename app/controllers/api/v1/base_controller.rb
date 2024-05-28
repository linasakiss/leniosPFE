module Api
  module V1
    class BaseController < ApiController
      def ping
        render json: { 'status': 'ok' }, status: :ok
      end

      def register_make_webhook
        make = Make.active.first
        if make&.update(make_params)
          render json: { 'status': 'ok' }, status: :ok
        else
          render json: { 'error': "Make integration Not active in Leanios. \n #{make&.errors&.full_messages}" }, status: :unprocessable_entity
        end
      end

      private

      def make_params
        params.require(:base).permit(
          :production_created_web_hook_url,
          :production_updated_web_hook_url,
          :transaction_created_web_hook_url,
          :transaction_updated_web_hook_url,
          :workorder_created_web_hook_url,
          :workorder_updated_web_hook_url,
          :order_created_web_hook_url,
          :order_updated_web_hook_url,
          :production_destroyed_web_hook_url,
          :transaction_destroyed_web_hook_url,
          :workorder_destroyed_web_hook_url,
          :order_destroyed_web_hook_url,
          :consumed_article_created_web_hook_url,
          :consumed_article_updated_web_hook_url,
          :consumed_article_destroyed_web_hook_url,
          :association_created_web_hook_url,
          :association_updated_web_hook_url,
          :association_destroyed_web_hook_url,
          :bom_updated_web_hook_url,
          :bom_created_web_hook_url,
          :operation_created_web_hook_url,
          :operation_updated_web_hook_url,
          :close_workorder_web_hook_url,
          :waste_created_web_hook_url,
          :waste_updated_web_hook_url,
          :waste_destroyed_web_hook_url,
          :operating_time_created_web_hook_url,
          :operating_time_updated_web_hook_url
        )
      end
    end
  end
end
