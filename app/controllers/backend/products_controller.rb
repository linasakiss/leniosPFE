module Backend
  class ProductsController < BackendController
    before_action :set_paper_trail_whodunnit
    before_action :check_admin_permissions!, only: %i[destroy destroy_characteristic]
    before_action :set_product, only: %i[show edit update destroy price_history destroy_characteristic update_picture destroy_picture estimation history_associations real_time_stock_check]
    before_action :decorate_product, only: %i[show edit update]

    def index
      @warehouses = Warehouse.undeleted_warehouse
      respond_to do |format|
        format.html do
          @products = Product.filtred_params(params).order(quantity: :desc).paginate(page: params[:page], per_page: 500)
        end

        format.json do
          @products = Product.all
          render json: @products.as_json(only: %i[id name unit])
        end
      end
    end

    def new_inplace
      @turbo_frame = params[:turbo_frame]
      @redirect_path = params[:redirect_path]
      @product = Product.new
    end

    def inplace_create
      @production = Production.new
      @users = User.undeleted_user.all
      params[:board_source] = params[:redirect_path] == '/production/board'
      @product = Product.new(product_params)
      @turbo_frame = params[:turbo_frame]
      if @product.save
        redirect_to params[:redirect_path]
      else
        render :new_inplace
      end
    end

    def show
      @association = Association.new
      @production = @product.productions.new
      @productions = @product.productions.includes(:user, :machine, order: :customer).last(20)
      @transactions = @product.transactions.includes(:product, :user, :quality_checks, :batch, :transactorable, :delivery_note, :warehouse, order: [:customer]).last(20).reverse
      @transactions.each { |t| t.quality_checks = t.quality_checks.select(&:assigned?) }
      @transaction_custom_props = CustomProperty.where(related_model: 'Transaction').to_a
    end

    def user_for_paper_trail
      current_user.email
    end

    def deleted_products
      @deleted_products = PaperTrail::Version.where(item_type: 'Product', event: 'destroy')
      @products = @deleted_products.map(&:reify)
    end

    def deleted_product
      version = PaperTrail::Version.find(params[:version_id])
      @product = version.reify
      @versions = @product.versions.includes(:item)
    end

    def history_product
      @product = Product.find(params[:id])
      @versions = @product.versions.includes(:item).reverse
    end

    def new
      @product = CustomPropertyDecorator.new(Product.new(is_final_product: true))
    end

    def edit; end

    def create
      @product = CustomPropertyDecorator.new(Product.new)
      @product.assign_attributes(product_params)
      @product.name.strip! if @product.name.present?
      # if params[:product_category]
      #   product_category = ProductCategory.find_or_create_by(name: params[:product_category].strip)
      #   product_category.update(final_product: @product.is_final_product) if @product.is_final_product
      #   product_category.update(raw_material: @product.is_component) if @product.is_component
      #   @product.product_category = product_category
      # end
      respond_to do |format|
        if @product.save
          format.html { redirect_to products_navigator_path(@product), notice: t('.created') }
          format.json { render :show, status: :created, location: products_path }
        else
          format.html { render :new }
          format.json { render json: @product.errors, status: :unprocessable_entity }
        end
      end
    end

    def create_warehouse_product
      warehouse = Warehouse.find(params[:id])
      product = Product.new(product_params)
      return redirect_to(warehouse, alert: t('.product_alert')) unless product.save

      warehouse.products << product
      redirect_to warehouse, notice: " #{t('.product_added')}#{warehouse.name}"
    end

    def update
      path = product_params[:custom_fields].present? ? products_navigator_path(@product, anchor: 'characteristic-panel') : products_navigator_path(@product)
      # product_category = ProductCategory.find_or_create_by(name: params[:product_category])
      # product_category.update(final_product: @product.is_final_product) if @product.is_final_product
      # product_category.update(raw_material: @product.is_component) if @product.is_component
      # product_category.name.strip! if product_category.name.present?
      # @product.product_category = product_category
      respond_to do |format|
        if @product.update(product_params)
          format.html { redirect_to path, notice: t('.product_updated') }
          format.json { render :show, status: :ok, location: @product }
        else
          format.html { render :edit }
          format.json { render json: @product.errors, status: :unprocessable_entity }
        end
      end
    end

    def destroy
      @product = Product.includes(:boms, boms: %i[associations operations], component_associations: :allocated_products, final_product_associations: :allocated_products).find(params[:id])
      redirect_path = params[:redirect_to] || overview_products_navigator_index_path
      respond_to do |format|
        if @product.destroy
          format.html { redirect_to redirect_path, notice: t('.product_destroyed') }
          format.json { head :no_content }
        else
          format.html { redirect_to redirect_path, alert: @product.errors.full_messages.join(' | ') }
        end
      end
    end

    def destroy_characteristic
      custom_fields = @product.custom_fields
      @product.update(custom_fields: custom_fields.without(params[:characteristic]))
      redirect_to products_navigator_path(@product, anchor: 'characteristic-panel'), notice: t('.product_updated')
    end

    def price_history; end

    def update_picture
      @product.picture.purge
      image = params[:product][:picture]
      Utils::Images::Processing.resize(image, 1200, 1200)
      @product.update(picture_params)
      redirect_to_back(anchor: '#product-structure', fallback_location: products_navigator_path(@product.id), notice: t('.notice'))
    end

    def destroy_picture
      @product.picture.purge
      redirect_to_back(anchor: '#product-structure', fallback_location: products_navigator_path(@product.id), notice: t('.picture_deleted'))
    end

    def estimation
      @bom = Bom.find(params[:bom_id]) if params[:bom_id]

      return unless @bom && params[:quantity]

      product = @bom.product
      quantity = params[:quantity].to_f

      totals = compute_product_estimates_for_estimation(product, quantity, Set.new)

      @estimated_min = totals[:estimated_min]
      @estimated_max = totals[:estimated_max]
    end

    def compute_product_estimates_for_estimation(product, quantity, visited_products)
      return { estimated_min: 0, estimated_max: 0 } if visited_products.include?(product.id)

      visited_products << product.id

      total_estimated_min = 0.0
      total_estimated_max = 0.0

      product.operations.each do |operation|
        oms = operation.operations_machines.select { |om| om.batch_size.to_f.positive? }
        next if oms.empty?

        time_per_unit_values = oms.map { |om| om.batch_duration.to_f / om.batch_size }
        min_time_per_unit = time_per_unit_values.min
        max_time_per_unit = time_per_unit_values.max

        estimated_min = quantity * min_time_per_unit
        estimated_max = quantity * max_time_per_unit

        total_estimated_min += estimated_min
        total_estimated_max += estimated_max
      end

      if product.default_bom&.associations
        product.default_bom.associations.each do |assoc|
          component = Product.find_by(id: assoc.component_id)
          next unless component

          component_quantity = assoc.proportion.to_f * quantity

          component_totals = compute_product_estimates_for_estimation(component, component_quantity, visited_products)

          total_estimated_min += component_totals[:estimated_min]
          total_estimated_max += component_totals[:estimated_max]
        end
      end

      {
        estimated_min: total_estimated_min,
        estimated_max: total_estimated_max
      }
    end

    def history_associations; end

    def real_time_stock_check
      return @alert = t('.no_active_integration') unless Serverless.active.any?

      response = Serverless.active.first.real_time_stock_check(@product.reference)

      return unless response

      case response.status
      when 200
        @success = true
        @product_quantity_per_warehouse = Oj.load(response.body)
        sync_stock(@product_quantity_per_warehouse, @product)
      when 400
        @success = false
        @alert = t('.error_from_integration')
      end
    end

    def sync_workorder_required_raw_material_stock
      return @alert = t('.no_active_integration') unless Serverless.active.any?

      @results = []
      @workorder = Workorder.find(params[:workorder_id])
      products = @workorder.product&.default_bom&.associations&.map(&:component)

      return unless products

      products.each do |product|
        next unless product.reference

        response = Serverless.active.first.real_time_stock_check(product.reference)
        next unless response

        case response.status
        when 200
          product_quantity_per_warehouse = Oj.load(response.body)
          sync_stock(product_quantity_per_warehouse, product)
          @results << { product: product, success: true, notice: t('.stock_sync_success', product: product.name) }
        when 400
          @results << { product: product, success: false, alert: t('.error_from_integration_with_product', product: product.name) }
        else
          @results << { product: product, success: false, alert: t('.unexpected_response', product: product.name, code: response.status) }
        end
      end
      success_count = @results.count { |r| r[:success] }
      failure_count = @results.count { |r| !r[:success] }

      # Build a dynamic message
      notice_message = if failure_count.zero?
                         t('.all_products_synced_successfully', count: success_count)
                       elsif success_count.zero?
                         t('.all_products_failed')
                       else
                         t('.partial_sync_notice', success: success_count, failed: failure_count)
                       end

      redirect_to production_operator_scanner_manufacturing_workorder_path(@workorder), notice: notice_message
    end

    def export_products_with_boms_excel
      @products = Product.ordered_by_reference.filtred_params(params).includes(default_bom: { associations: :component }, active_bom: { associations: :component })
      respond_to do |format|
        format.xlsx do
          render xlsx: 'export_products_with_boms_excel',
                 filename: "products_with_boms_#{Time.zone.today}.xlsx"
        end
      end
    end

    private

    def set_product
      @product = Product.find(params[:id])
    end

    def product_params
      params.require(:product).permit(:name, :unit, :quantity, :weight, :expiration_date, :is_component, :tag_name, :is_semi_finished, :is_final_product, :reference, :customer_reference, :default_warehouse_id, :product_category, :code, :lead_time, :stock_min, :alert_duration, :stock_max, *custom_properties, custom_fields: {}, product_category_ids: [])
    end

    def picture_params
      params.require(:product).permit(:picture)
    end

    def decorate_product
      @product = CustomPropertyDecorator.new(@product)
    end

    def check_edit_default_warehouse_access(_object, _field)
      user_has_role_admin?
    end

    def sync_stock(data, product)
      ActiveRecord::Base.transaction do
        product.transactions.destroy_all
        product.warehouses_products.destroy_all
        data.each do |item|
          warehouse = Warehouse.find_or_create_by(reference: item['warehouse_reference']) do |w|
            w.name = (item['warehouse'].presence || item['warehouse_reference'].gsub(/-nil|-None|-$/, ''))
          end
          warehouse.save if warehouse.changed?
          batch = Batch.find_or_initialize_by(number: item['lot'])
          batch.assign_attributes(
            quantity: item['quantity'],
            product: product,
            image_stock_source: true,
            image_stock_time: Time.zone.now,
            number: item['lot']
          )
          batch.save if batch.changed?
          Transaction.create!(
            product: product,
            warehouse: warehouse,
            transaction_type: 'in',
            quantity: item['quantity'],
            transactorable: current_user,
            batch_id: batch.id,
            date: Time.zone.now
          )
        end
      end
    end

    def generate_products_with_boms_csv
      CSV.generate(headers: true) do |csv|
        csv << ['Product Reference', 'Product Name', 'Component Reference', 'Component Name', 'Proportion']

        Product.includes(boms: { associations: :component }).find_each do |product|
          next unless product.default_bom

          product.default_bom.associations.each do |assoc|
            component = assoc.component
            csv << [
              product.reference,
              product.name,
              component&.reference,
              component&.name,
              assoc.proportion
            ]
          end
        end
      end
    end

    def custom_properties
      CustomProperty.where(related_model: 'Product').pluck(:internal_name)
    end
  end
end
