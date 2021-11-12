module Admin
  class SubscriptionTypesController < AdminController
    before_action :find_subscription_type, only: %i[show edit update destroy]

    def new
      @subscription_type = SubscriptionType.new
    end

    def index
      @subscription_types = SubscriptionType.all
    end

    def create
      @subscription_type = SubscriptionType.new(subscription_type_params)
      if @subscription_type.save
        redirect_to admin_subscription_types_path, notice: "Type d'abonnement créé avec succès"
      else
        render 'new', alert: 'une erreur a eu lieu'
      end
    end

    def show; end

    def edit; end

    def update
      if @subscription_type.update(subscription_type_params)
        redirect_to admin_subscription_types_path, notice: "Type de d'abonnment mis a jour avec succès"
      else
        render 'new', alert: 'une erreur a eu lieu'
      end
    end

    def destroy
      respond_to do |format|
        if @subscription_type.destroy
          format.html { redirect_to admin_subscription_types_path, notice: 'Type Abonnement enlevé avec succès' }
          format.json { head :no_content }
        else
          format.json { render json: @subscription.errors, status: :unprocessable_entity }
        end
      end
    end

    private

    def subscription_type_params
      params.require(:subscription_type).permit(:name, :stock, :ordering, :manufacturing, :user_included,
                                                :base_price, :portal, :supply, :bi, :max_orders, :max_productions, :max_warehouse_transactions, :max_portals)
    end

    def find_subscription_type
      @subscription_type = SubscriptionType.find(params[:id])
    end
  end
end
