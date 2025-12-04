module Supply
  class SuppliersController < SupplyController
    skip_before_action :check_company_type, only: %i[new_inplace inplace_create]
    skip_before_action :check_supply_permissions!, only: %i[new_inplace inplace_create]

    before_action :set_customer, only: %i[show edit update destroy]

    def index
      @suppliers = Supplier.all.filtred_params(params).paginate(page: params[:page], per_page: 100)
    end

    def new
      @supplier = Supplier.new
    end

    def create
      @supplier = Supplier.new(supplier_params)
      if @supplier.save
        redirect_to @supplier, notice: t('.notice')
      else
        render :new, alert: t('.alert')
      end
    end

    def show
      @transaction = Transaction.joins(batch: :supplier).where(suppliers: { id: @supplier.id })
    end

    def edit; end

    def update
      if @supplier.update(supplier_params)
        redirect_to @supplier, notice: t('.notice')
      else
        render :edit, alert: t('.alert')
      end
    end

    def destroy
      if @supplier.destroy
        redirect_to suppliers_path, notice: t('.notice')
      else
        redirect_to @supplier, alert: t('.alert')
      end
    end

    def new_inplace
      @warehouse_id = params[:warehouse_id]
      @product_id = params[:product_id]
      @supplier = Supplier.new
    end

    def inplace_create
      @supplier = Supplier.new(supplier_params)
      @selected_batch = true
      @product_id = params[:product_id]
      @warehouse_id = params[:warehouse_id]

      if @supplier.save
        if @product_id
          redirect_to new_in_place_warehouse_transactions_path(@warehouse_id, product_id: @product_id, selected_batch: @selected_batch)
        else
          redirect_to new_in_place_warehouse_transactions_path(@warehouse_id, selected_batch: @selected_batch)
        end
      else
        render :new_inplace
      end
    end

    private

    def supplier_params
      params.require(:supplier).permit(:name, :contact_name, :telephone, :email, :portal_url, :reference)
    end

    def set_customer
      @supplier = Supplier.find(params[:id])
    end
  end
end
