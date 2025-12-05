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

    def import_suppliers
      suppliers_params['rows'].map do |supplier_data|
        supplier = Supplier.find_by(reference: supplier_data['reference']) if supplier_data['reference'].present?
        supplier ||= Supplier.find_by(name: supplier_data['name']) if supplier_data['name'].present?
        supplier ||= Supplier.new
        supplier.created_at = Time.zone.now if supplier.created_at.nil?
        supplier.updated_at = Time.zone.now if supplier.updated_at.nil?
        supplier.contact_name = supplier_data['contact_name'] if supplier_data['contact_name'].present?
        supplier.reference = supplier_data['reference'] if supplier_data['reference'].present?
        supplier.name = supplier_data['name'] if supplier_data['name'].present?
        supplier.foreign_id = supplier_data['foreign_id'] if supplier_data['foreign_id'].present?
        supplier.email = supplier_data['email'] if supplier_data['email'].present?
        supplier.telephone = supplier_data['telephone'] if supplier_data['telephone'].present?
        supplier.save if supplier.changed?
      end
      render json: {}, status: :ok
    end

    def import_productions
      productions = productions_params['rows'].map do |production|
        final_product = Product.find_or_initialize_by(reference: production['reference'])
        machine = Machine.find_by(reference: production['machine_reference'])

        {
          number: production['number'],
          user_id: production['user_id'],
          product_id: final_product.id,
          quantity: production['quantity'],
          machine_id: machine.id,
          total_weight: production['total_weight'],
          date: Time.zone.parse(production['date']),
          duration: production['duration'],
          order_id: production['order_id'],
          created_at: Time.zone.now,
          updated_at: Time.zone.now
        }
      end

      valid_productions = []
      invalid_productions = []

      productions.each do |production|
        if Production.new(production).valid?
          valid_productions << production
        else
          invalid_productions << production
        end
      end

      result = Production.insert_all(valid_productions) if valid_productions.present?
      logger.info result
      render json: {}, status: :ok
    end

    def import_downtime_issues
      downtime_issues = downtime_issues_params['rows'].map do |downtime_issue|
        downtime_issue['created_at'] = Time.zone.now
        downtime_issue['updated_at'] = Time.zone.now

        rate = downtime_issue['rate'].to_f
        if rate.zero?
          rate = 50.0
        end
        downtime_issue['rate'] = rate

        downtime_issue
      end

      valid_downtime_issues = []
      invalid_downtime_issues = []

      downtime_issues.each do |downtime_issue|
        downtime_issue_record = DowntimeIssue.new(downtime_issue)
        if downtime_issue_record.valid?
          valid_downtime_issues << downtime_issue
        else
          invalid_downtime_issues << downtime_issue
        end
      end

      if valid_downtime_issues.present?
        result = DowntimeIssue.insert_all(valid_downtime_issues)
        logger.info result
      end

      render json: { success: true }, status: :ok
    rescue StandardError => e
      logger.error "Error importing downtime issues: #{e.message}"
      render json: { error: e.message }, status: :unprocessable_entity
    end

    def import_associations
      associations_params['rows'].map do |product|
        final_product = Product.find_or_initialize_by(reference: product['reference'])
        final_product.name = product['name']
        final_product.code = product['code']
        final_product.is_final_product = true

        if product['category_name'].present?
          category = ProductCategory.find_or_create_by(name: product['category_name'])
          final_product.product_categories << category unless final_product.product_categories.include?(category)
        end

        final_product.save! if final_product.changed?

        component = Product.find_or_initialize_by(reference: product['component_reference'])

        component.name = product['component_name']
        component.code = product['component_code']
        component.unit = product['component_unit']
        component.save! if component.changed?
        bom = Bom.find_or_create_by(reference: product['bom_reference'], product_id: final_product.id)
        bom.name = product['bom_name'] if product['bom_name']
        bom.save
        association = Association.find_or_initialize_by(bom_id: bom.id, final_product_id: final_product.id, component_id: component.id)
        proportion = product['proportion'].to_f
        total_proportion = product['total_proportion'].to_f
        association.proportion = if total_proportion.positive? && proportion.positive?
                                   proportion / total_proportion
                                 else
                                   0
                                 end
        association.unit = product['association_unit']
        association.save! if association.changed?
      end

      render json: {}, status: :ok
    end

    private

    def associations_params
      params.require(:usecsv_importer).permit(rows: %i[name reference code unit category_name total_proportion proportion association_unit bom_reference bom_name component_name component_reference component_code component_unit '], user: {}, metadata: {})
    end

    def downtime_issues_params
      params.require(:usecsv_importer).permit(rows: %i[name rate], user: {}, metadata: {})
    end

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

    def data
      @data ||= JSON.parse(request.body.read)
    end

    def security_check
      return head(:forbidden) unless headers['WEBHOOK_SECRET'] == '02d1d433-5ae2-4da5-9967-9bdaa7f1e5df'
    end

    def productions_params
      params.require(:usecsv_importer).permit(rows: %i[number user_id quantity date total_weight duration machine_reference order_id reference])
    end

    def suppliers_params
      params.require(:usecsv_importer).permit(rows: %i[name contact_name email telephone reference foreign_id])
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
