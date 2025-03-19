module Backend
  class BatchGroupsController < BackendController
    before_action :find_batch_group, only: %i[show add_batch destroy edit update]
    before_action :set_paper_trail_whodunnit

    def user_for_paper_trail
      current_user.email
    end

    def deleted_batch_groups
      @deleted_batch_groups = PaperTrail::Version.where(item_type: 'BatchGroup', event: 'destroy')
    end

    def history
      @batch_group = BatchGroup.find(params[:id])
      @versions = @batch_group.versions.includes(:item).reverse
    end

    def deleted_batch_group
      version = PaperTrail::Version.find(params[:version_id])
      @batch_group = version.reify
      @versions = @batch_group.versions.includes(:item)
    end

    def index
      @batch_groups = BatchGroup.all
      respond_to do |format|
        format.html do
          @batch_groups = @batch_groups.available.paginate(page: params[:page], per_page: 100)
          @unavailable_batch_groups = Batch.unavailable.filtred_params(params).paginate(page: params[:page], per_page: 100)
        end
      end
    end

    def new
      @batch_group = BatchGroup.new
      @product = Product.find(params[:product_id])
    end

    def show
      @batches = @batch_group.batches
      @warehouses = Warehouse.all
    end

    def new_batch_group
      @batch_group = BatchGroup.new
    end

    def add_batch
      @warehouse = Warehouse.find_by(id: @batch_group.warehouse_id)
      @transaction = Transaction.new(warehouse: @warehouse, transaction_type: 'in')
    end

    def create
      @batch_group = BatchGroup.new(batch_group_params)
      # @batch_group.update(number: @batch_group.number_from_id, details: { product_name: @batch_group.product.name, number: @batch_group.number_from_id, quantity: @batch_group.quantity })
      if @batch_group.save
        redirect_to batch_groups_path, notice: t('.notice')
      else
        render :new
      end
    end

    def destroy
      if @batch_group.destroy
        redirect_to batch_groups_path, notice: t('.notice')
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @batches = Batch.where(batch_group_id: [nil, @batch_group.id])
                      .includes(:product, :supplier)
                      .select(:id, :number, :product_id, :supplier_id, :quantity, :locked_quantity, :production_date, :expiration_date)
      @product_id = @batch_group.product_id
    end

    def update
      if @batch_group.update(batch_group_params)
        # Batch.where(id: params[:batch_group][:batch_ids]).update_all(batch_group_id: @batch_group.id)
        redirect_to batch_group_path(@batch_group), notice: t('batch_group.updated_successfully')
      else
        @batches = Batch.where(batch_group_id: nil)
        render :add_batch, status: :unprocessable_entity
      end
    end

    def batch_group_params
      params.require(:batch_group).permit(:uuid, :number, :quantity, :locked_quantity, :supplier_id, :expiration_date, :production_date, :product_id, :details, :workorder_id, :packaging_id, :warehouse_id, batch_ids: [])
    end

    private

    def find_batch_group
      @batch_group = BatchGroup.find(params[:id])
    end
  end
end
