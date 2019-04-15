module Backend
class WarehousesController < BackendController
  before_action :find_warehouse, only: [:show, :edit, :update, :create_warehouse_product, :destroy]

  def index
    @warehouses = @current_company.warehouses.all
  end

  def show
    @transaction = @warehouse.transactions.new
    @products = @warehouse.products.paginate(:page => params[:page], per_page: 25)
  end

  def new
    @warehouse = @current_company.warehouses.new
  end

  def edit; end

  def create
    @warehouse = @current_company.warehouses.new(warehouse_params)
		if @warehouse.save
			redirect_to @warehouse, notice: 'Entrepot créé avec succès'
		else
			render 'new', alert: 'une erreur a eu lieu'
		end
  end

  def update
    if @warehouse.update(warehouse_params)
			redirect_to @warehouse
		else
			render 'edit', alert: 'une erreur a eu lieu'
		end
  end

  def destroy
    @warehouse.destroy
		redirect_to warehouses_path, notice: 'Entrepot supprimé avec succès'
  end


  private

	def find_warehouse
		@warehouse = @current_company.warehouses.find(params[:id])
	end

	def warehouse_params
		params.require(:warehouse).permit(:name, :description)
	end
end
end
