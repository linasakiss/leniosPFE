module Api
  module V1
    class ConsumedArticlesController < ApiController
      before_action :set_consumed_article, only: %i[show update]

      def index
        @consumed_article = ConsumedArticle.all
        render json: @consumed_article, status: :ok
      end

      def show
        @consumed_article = ConsumedArticle.find_by(id: params[:id])
        if @consumed_article.nil?
          error_info = { error: 'consumed_article-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          render json: @consumed_article, status: :ok
        end
      end

      def create
        @consumed_article = ConsumedArticle.new(consumed_article_params)
        if @consumed_article.save
          render json: @consumed_article, status: :ok
        else
          render json: { errors: @consumed_article.errors }, status: :unprocessable_entity
        end
      end

      def update
        if @consumed_article.update(consumed_article_params)
          render json: @consumed_article, status: :ok
        else
          render json: { errors: @consumed_article.errors }, status: :unprocessable_entity
        end
      end

      private

      def set_consumed_article
        @consumed_article = ConsumedArticle.find(params[:id])
      end

      def consumed_article_params
        params.require(:consumed_article).permit(:production_id, :quantity, :cost, :scrap_rate, :unit, :product_id, :reference)
      end
    end
  end
end
