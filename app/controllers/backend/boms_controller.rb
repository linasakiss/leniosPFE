module Backend
  class BomsController < BackendController
    before_action :find_product, except: %i[index]
    before_action :find_bom, only: %i[update destroy edit activate set_default set_to_draft]

    def index
      @boms = Bom.undeleted_bom
    end

    def new
      @bom = @product.boms.new
    end

    def edit; end

    def update
      if @bom.update(bom_params)
        respond_to do |format|
          format.html do
            redirect_to products_navigator_path(@product, bom_id: @bom.id), notice: t('.bom_updated')
          end
        end
      else
        render :edit
      end
    end

    def create
      @bom = @product.boms.new(bom_params)
      if @bom.save
        if params[:bom][:origin] == 'overview'
          respond_to do |format|
            format.html do
              redirect_to products_navigator_path(@product, bom_id: @bom.id)
            end
          end
        else
          respond_to do |format|
            format.turbo_stream { redirect_to new_product_association_path(@product, bom_id: @bom.id, origin: :overview) }
          end
        end
      else
        respond_to do |format|
          format.turbo_stream do
            render turbo_stream: [
              turbo_stream.replace(
                'bom-form',
                partial: 'backend/boms/form',
                locals: { product: @product, bom: @bom },
                target: "new_bom-#{@bom.id}"
              )
            ]
          end
        end
      end
    end

    def destroy
      if @bom.soft_delete
        redirect_to products_navigator_path(@product), notice: t('.bom_destroyed')
      else
        render :index
      end
    end

    def activate
      @bom.update(status: 1)
      redirect_to products_navigator_path(params[:parent_product_id], bom_id: params[:parent_bom_id])
    end

    def set_default
      @bom.update(status: 2)
      @product.boms.where.not(id: @bom.id).where(status: 2).update_all(status: 1)

      redirect_to products_navigator_path(params[:parent_product_id], bom_id: params[:parent_bom_id])
    end

    def set_to_draft
      @bom.update(status: 0)
      redirect_to products_navigator_path(params[:parent_product_id], bom_id: params[:parent_bom_id])
    end

    def clone_select
      @boms = []
      @product = Product.find(params[:product_id])
      new_bom = Bom.find params[:product][:bom_id]
      @product.clone_bom(new_bom, "clone - #{new_bom.name}")

      redirect_to products_navigator_path(@product)
    end

    def new_clone
      @products = Product.all
      @product = Product.find params[:old_product_id] if params[:old_product_id]
      @boms = @product.boms.undeleted_bom
      @old_bom = Bom.find params[:id]
      @bom = @product.boms.new(name: "clone - #{@old_bom.name}")
    end

    def clone
      @products = Product.all
      old_bom = Bom.find(params[:id])
      product = Product.find(bom_params[:product_id])
      product.clone_bom(old_bom, bom_params[:name], bom_params[:reference])
      redirect_to products_navigator_path(product)
    end

    def synchronize
      @bom = Bom.find(params[:id])
      if @bom.on_update_integrations_callbacks
        redirect_to "#{products_navigator_path(params[:product_id], bom_id: params[:bom_id])}#product-structure", notice: t('.bom_synchronized')
      else
        redirect_to "#{products_navigator_path(params[:product_id], bom_id: params[:bom_id])}#product-structure", alert: t('.bom_not_synchronized')
      end
    end

    private

    def find_product
      @product = Product.find(params[:product_id])
    end

    def find_bom
      @bom = Bom.find(params[:id])
    end

    def bom_params
      params.require(:bom).permit(:name, :reference, :bom_id, :product_id, :default_bom)
    end
  end
end
