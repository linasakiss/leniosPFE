module Ordering
  class CustomersController < OrderingController
    before_action :set_customer, only: %i[show edit update destroy]

    def index
      @customers = Customer.all.filtred_params(params).paginate(page: params[:page], per_page: 100)
    end

    def new
      @customer = Customer.new
    end

    def new_inplace
      @turbo_frame = params[:turbo_frame]
      @redirect_path = params[:redirect_path]
      @customer = Customer.new
    end

    def inplace_create
      @customer = Customer.new(customer_params)
      @turbo_frame = params[:turbo_frame]
      @redirect_path = params[:redirect_path]
      if @customer.save
        redirect_to params[:redirect_path]
      else
        render :new_inplace
      end
    end

    def create
      @customer = Customer.new(customer_params)
      if @customer.save
        redirect_to @customer, notice: t('.notice')
      else
        render :new, alert: t('.alert')
      end
    end

    def show
      @orders = Order.external.includes(:customer).where(customer_id: params[:id]).filtred_params(params).order(step: :asc).paginate(page: params[:page], per_page: 100)
    end

    def edit; end

    def update
      if @customer.update(customer_params)
        redirect_to @customer, notice: t('.notice')
      else
        render :edit, alert: t('.alert')
      end
    end

    def destroy
      if @customer.destroy
        redirect_to customers_path, notice: t('.notice')
      else
        redirect_to @customer, alert: t('.alert')
      end
    end

    private

    def customer_params
      params.require(:customer).permit(:name, :contact_name, :telephone, :email, :note, :reference)
    end

    def set_customer
      @customer = Customer.find(params[:id])
    end
  end
end
