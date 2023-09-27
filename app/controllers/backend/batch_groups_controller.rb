module Backend
  class BatchGroupsController < BackendController
    before_action :find_batch_group, only: %i[show destroy edit update]

    def index
      @batch_groups = BatchGroup.all
      respond_to do |format|
        format.html do
          @batch_groups = @batch_groups.paginate(page: params[:page], per_page: 100)
          @unavailable_batch_groups = Batch.unavailable.filtred_params(params).paginate(page: params[:page], per_page: 100)
        end
      end
    end

    def new
      @batch_group = BatchGroup.new
      @product = Product.find(params[:product_id])
    end

    def show; end

    def create
      @batch_group = BatchGroup.new(batch_group_params)
      @batch_group.update(number: @batch_group.number_from_id, details: { product_name: @batch_group.product.name, number: @batch_group.number_from_id, quantity: @batch_group.quantity, production_date: Time.zone.now })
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
      @product = @batch_group.product
    end

    def update
      if @batch_group.update(batch_group_params)
        redirect_to batch_groups_path
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def batch_group_params
      params.require(:batch_group).permit(:uuid, :number, :quantity, :locked_quantity, :supplier_id, :expiration_date, :production_date, :product_id, :details, :workorder_id, :packaging_id, batch_ids: [])
    end

    private

    def find_batch_group
      @batch_group = BatchGroup.find(params[:id])
    end
  end
end
