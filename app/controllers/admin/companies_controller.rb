module Admin
  class CompaniesController < AdminController
    before_action :find_company, only: %i[show edit update production_chart workorder_chart transaction_chart destroy]
    before_action :find_company_types
    around_action :choose_tenant, only: %i[show production_chart workorder_chart transaction_chart]
    before_action :usage_limits, only: [:show]

    def new
      @company = Company.new
      @users = Apartment::Tenant.switch(@company.subdomain) do
        User.undeleted_user.where(company_id: @company.id) || []
      end
    end

    def index
      @companies = Company.all
    end

    def create
      @company = Company.new(company_params)
      if @company.save
        redirect_to admin_company_path(@company), notice: 'société créée avec succès'
      else
        render 'new', alert: 'une erreur a eu lieu'
      end
    end

    def show
      @subscriptions = Subscription.where(company_id: params[:id])
      @employees = User.undeleted_user
    end

    def usage_limits
      Apartment::Tenant.switch(@company.subdomain) do
        @orders = Order.group_by_month(:created_at).count
        @productions = Production.group_by_month(:date).count
        @transactions = Transaction.group_by_month(:date).count
        @portals = Portal.group_by_month(:created_at).count
        @formulas = Formula.all
      end
      Apartment::Tenant.switch('public') do
        @max_orders = Subscription.where(company_id: params[:id]).last&.subscription_type&.max_orders
        @max_productions = Subscription.where(company_id: params[:id]).last&.subscription_type&.max_productions
        @max_transactions = Subscription.where(company_id: params[:id]).last&.subscription_type&.max_warehouse_transactions
        @max_portals = Subscription.where(company_id: params[:id]).last&.subscription_type&.max_portals
      end
      @orders_limit = limit_counter(@orders, @max_orders)
      @productions_limit = limit_counter(@productions, @max_productions)
      @transactions_limit = limit_counter(@transactions, @max_transactions)
      @portals_limit = limit_counter(@portals, @max_portals)
    end

    def production_chart
      render json: Production.group_by_month(:date).count.chart_json
    end

    def workorder_chart
      render json: Workorder.group_by_month(:created_at).count.chart_json
    end

    def transaction_chart
      render json: Transaction.unscoped.group_by_month(:created_at).count.chart_json
    end

    def edit
      @users = Apartment::Tenant.switch(@company.subdomain) do
        User.undeleted_user.where(company_id: @company.id) || []
      end
    end

    def update
      if @company.update(company_params)
        redirect_to admin_company_path(@company), notice: 'société mise a jour avec succès'
      else
        render 'edit', alert: 'une erreur a eu lieu'
      end
    end

    def destroy
      respond_to do |format|
        if @company.name.eql?(company_destroy_params[:company_name]) && @company.subdomain.eql?(company_destroy_params[:company_subdomain])
          if @company.destroy && clean_portals
            format.html { redirect_to admin_companies_path, notice: t('.notice_delete') }
            format.json { head :no_content }
          else
            format.json { render json: @company.errors, status: :unprocessable_entity }
          end
        else
          format.html { redirect_to admin_company_path(@company.id), alert: t('.notice_error') }
        end
      end
    end

    private

    def company_params
      params.require(:company).permit(:company_type_id, :name, :description, :subdomain, :locale_lang, :email, :phone_number, :address,
                                      :manufacturing_operator_view_feature,
                                      :manufacturing_smart_planner_feature,
                                      :out_of_shift_feature,
                                      :cost_feature,
                                      :connected_factory,
                                      :receive_weekly_mails,
                                      :default_currency,
                                      :tracaebility_feature,
                                      :locked,
                                      :display_internal_orders,
                                      :stock_picking_view_feature,
                                      :production,
                                      :stock,
                                      :orders,
                                      :supply,
                                      :iot,
                                      user_email: [])
    end

    def company_destroy_params
      params.require(:company).permit(:company_name, :company_subdomain)
    end

    def find_company
      if params[:id].present?
        @company = Company.find(params[:id])
      elsif params[:company_id].present?
        @company = Company.find(params[:company_id])
      end
    end

    def find_company_types
      @companie_types = CompanyType.all
    end

    def limit_counter(usage, max)
      (usage.count * 100 / max) unless max.nil?
    end

    def clean_portals
      @company.portals.each(&:destroy)
      if @company.portals.count.zero?
        true
      else
        false
      end
    end
  end
end
