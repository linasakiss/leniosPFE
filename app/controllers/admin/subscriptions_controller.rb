module Admin
  class SubscriptionsController < AdminController
    before_action :find_company, only: %i[new show edit update]
    before_action :find_subscription, only: %i[show edit update destroy]
    before_action :find_subscription_types, only: %i[new show edit update]

    def new
      @subscription = Subscription.new
    end

    def index
      @subscription = Subscription.includes(:company, :subscription_type).all
    end

    def create
      @subscription = Subscription.new(subscription_params)
      if @subscription.save
        redirect_to admin_subscriptions_path, notice: 'Abonnement créé avec succès'
      else
        render 'new', alert: 'une erreur a eu lieu'
      end
    end

    def show; end

    def edit; end

    def update
      if @subscription.update(subscription_params)
        redirect_to admin_subscription_path, notice: 'Abonnement mis a jour avec succès'
      else
        render 'new', alert: 'une erreur a eu lieu'
      end
    end

    def destroy
      respond_to do |format|
        if @subscription.destroy
          format.html { redirect_to admin_subscriptions_path, notice: 'Abonnement enlevé avec succès' }
          format.json { head :no_content }
        else
          format.json { render json: @subscription.errors, status: :unprocessable_entity }
        end
      end
    end

    private

    def subscription_params
      params.require(:subscription).permit(:start_date, :end_date, :state, :total_price, :subscription_type_id, :company_id)
    end

    def find_subscription_types
      @subscription_types = SubscriptionType.all
    end

    def find_subscription
      @subscription = Subscription.find(params[:id])
    end

    def find_company
      @companies = Company.all
    end
  end
end
