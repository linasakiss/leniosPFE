module Api
  module V1
    class BaseController < ApiController
      def ping
        render json: { 'status': 'ok' }, status: :ok
      end
    end
  end
end
