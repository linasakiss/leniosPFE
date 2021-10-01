module Api
  module V1
    class ProductionsController < ApiController
      def index
        @productions = Production.last(50)
        render json: @productions, status: :ok
      end
    end
  end
end
