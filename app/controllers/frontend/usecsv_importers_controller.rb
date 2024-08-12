module Frontend
  class UsecsvImportersController < FrontendController
    layout false
    skip_before_action :verify_authenticity_token
    # before_action :security_check
    before_action :switch_tenant_and_adminuser_check

    def import_products
      products = products_params['rows'].map do |product|
        product['created_at'] = Time.zone.now
        product['updated_at'] = Time.zone.now
        product['is_component'] = products_params.dig('metadata', 'is_component')
        product['is_semi_finished'] = products_params.dig('metadata', 'is_semi_finished')
        product['is_final_product'] = products_params.dig('metadata', 'is_final_product')

        # Handle category association
        category_name = product['category_name']
        product.delete('category_name')
        if category_name
          category = ProductCategory.find_or_create_by(name: category_name)
          product['product_category_ids'] = category.uuid
        end

        product
      end

      valid_products = []
      invalid_products = []

      products.each do |product|
        if Product.new(product).valid?
          Product.create(product)
          valid_products << product
        else
          logger.error "Invalid product data: #{Product.new(product).errors.full_messages.join(', ')}"
          invalid_products << product
        end
      end
      render json: {}, status: :ok
    end

    def import_portal_order_items
      portal_security_check!
      find_portal_order
      Apartment::Tenant.switch! @portal.supplier.subdomain
      portal_order_items_params['rows'].each do |item|
        product = item['code'] ? Product.find_by(code: item['code']) : Product.find_by(reference: item['reference'])
        portal_product = @portal.portal_products.find_by(product_uuid: product.uuid) if product
        if portal_product
          @portal_order.portal_order_items.new(product_uuid: product.uuid, portal_product_id: portal_product.id, quantity: item['quantity'])
        else
          @portal_order.errors.add(:base, "Product with code or reference: #{item['code'] || item['reference']} , is not available in this portal")
        end
      end
      @portal_order.save
      logger.info @portal_order
      # Turbo::StreamsChannel.broadcast_update_to('portal_order_item_import', target: 'cart', partial: 'portal_core/frontend/portals/cart', locals: { portal: @portal, portal_order: @portal_order, user_uuid: data.dig('user', 'userId') })
      render json: {}, status: :ok
    end

    def import_operators
      operators = operators_params['rows'].map do |operator|
        operator['created_at'] = Time.zone.now
        operator['updated_at'] = Time.zone.now
        operator
      end
      valid_operators = []
      invalid_operators = []

      operators.each do |operator|
        if Operator.new(operator).valid?
          valid_operators << operator
        else
          invalid_operators << operator
        end
      end

      result = Operator.insert_all(valid_operators) if valid_operators.present?
      logger.info result
      render json: {}, status: :ok
    end

    def import_associations
      associations_params['rows'].map do |product|
        final_product = Product.find_or_initialize_by(reference: product['reference'])
        final_product.name = product['name']
        final_product.code = product['code']
        final_product.is_final_product = true
        final_product.save! if final_product.changed?

        component = Product.find_or_initialize_by(reference: product['nomenclature_reference'])
        component.name = product['nomenclature_name']
        component.code = product['nomenclature_code']
        component.save! if component.changed?
        association = Association.find_or_initialize_by(final_product_id: final_product.id, component_id: component.id)
        association.proportion = product['proportion'].to_f / product['total_proportion'] if product['total_proportion'].to_f.positive? && product['proportion'].to_f.positive?
        association.unit = product['nomenclature_unit']
        association.save! if association.changed?
      end
      render json: {}, status: :ok
    end

    def import_machines
      machines = machines_params['rows'].map do |machine|
        machine['created_at'] = Time.zone.now
        machine['updated_at'] = Time.zone.now

        if machine['area'].present?
          area_name = machine['area']
          machine.delete('area')
          area = Area.find_or_create_by(name: area_name)
          machine['area_id'] = area.id
        end
        machine
      end

      valid_machines = []
      invalid_machines = []
      machines.each do |machine|
        if Machine.new(machine).valid?
          valid_machines << machine
        else
          invalid_machines << machine
        end
      end

      result = Machine.insert_all(valid_machines) if valid_machines.present?
      logger.info result
      render json: {}, status: :ok
    end

    private

    def products_params
      params.require(:usecsv_importer).permit(rows: %i[reference name code category_name], user: {}, metadata: {})
    end

    def portal_order_items_params
      params.require(:usecsv_importer).permit(rows: %i[reference code quantity], user: {}, metadata: {})
    end

    def operators_params
      params.require(:usecsv_importer).permit(rows: %i[number full_name], user: {}, metadata: {})
    end

    def machines_params
      params.require(:usecsv_importer).permit(rows: %i[name description reference area], user: {}, metadata: {})
    end

    def associations_params
      params.require(:usecsv_importer).permit(rows: %i[name reference code proportion nomenclature_name nomenclature_reference nomenclature_code total_proportion nomenclature_unit], user: {}, metadata: {})
    end

    def data
      @data ||= JSON.parse(request.body.read)
    end

    def security_check
      return head(:forbidden) unless headers['WEBHOOK_SECRET'] == '02d1d433-5ae2-4da5-9967-9bdaa7f1e5df'
    end

    def switch_tenant_and_adminuser_check
      current_company = Company.find_by(subdomain: data.dig('metadata', 'subdomain'))
      return head(:forbidden) unless current_company

      Apartment::Tenant.switch! current_company.subdomain
      user = User.undeleted_user.find_by(uuid: data.dig('user', 'userId'))
      return head(:forbidden) unless user&.has_role?(:administrator)
    end

    def portal_security_check!
      @portal = Portal.find_by(uuid: data.dig('metadata', 'portal_uuid'))
      return head(:forbidden) unless @portal

      portal_user = @portal.portal_users.find_by(user_uuid: data.dig('user', 'userId'))
      return head(:forbidden) unless portal_user
    end

    def find_portal_order
      return @portal_order = @portal.portal_orders.find_by(uuid: params[:portal_order_uuid]) if params[:portal_order_uuid]
      return @portal_order = @portal.portal_orders.cart.last if @portal.portal_orders.cart.any?

      @portal_order = @portal.portal_orders.new
    end
  end
end
