module Backend
  class IntegrationsController < BackendController
    before_action :set_integration, only: %i[show edit update execute_action show]
    before_action :check_admin_permissions!, except: %i[execute_action show]
    def index; end

    def new
      @integration = Integration.new(type: params[:type])
    end

    def edit; end

    def create
      @integration = Integration.new(type: params[:type])
      @integration.attributes = integration_params
      respond_to do |format|
        if @integration.save
          format.html { redirect_to integrations_path, notice: t('.notice') }
          format.json { render :show, status: :created, location: integrations_path }
        else
          format.html { render :new }
          format.json { render json: @integration.errors, status: :unprocessable_entity }
        end
      end
    end

    def update
      respond_to do |format|
        if @integration.update(integration_params)
          format.html { redirect_to integrations_path, notice: t('.notice') }
          format.json { render :show, status: :ok, location: @integration }
        else
          format.html { render :edit }
          format.json { render json: @integration.errors, status: :unprocessable_entity }
        end
      end
    end

    def show; end

    def execute_action
      check_any_of_admin_permissions!
      case @integration.type

      when 'Quermes'
        success = @integration.execute_view_action(params[:view_action_name], params[:data])
        success_message = t('.notice')
        if @integration.execute_view_action(params[:view_action_name], params[:data])
          redirect_to_back(fallback_location: root_path, notice: t('.notice_print'))
        else
          redirect_to_back(fallback_location: root_path, alert: t('.alert'))
        end
      when 'Odoo'
        success = @integration.execute_view_action(params[:view_action_name])
        success_message = t('.notice_sync')
      when 'Swiver'
        success = @integration.execute_view_action(params[:view_action_name])
        success_message = t('.notice_sync')
      else
        success = false
      end

      if success
        redirect_to_back(fallback_location: root_path, notice: success_message)
      else
        redirect_to_back(fallback_location: root_path, alert: t('.alert'))
        @integration.execute_view_action(params[:view_action_name])
      end
    end

    private

    def set_integration
      @integration = Integration.find(params[:id])
    end

    def integration_params
      base_params = params
                    .require(@integration.type.downcase)
                    .permit(@integration.connection_paramaters.keys + %i[status type])

      if base_params[:status].present? && base_params[:status] =~ /\A\d+\z/
        base_params[:status] = Integration.statuses.key(base_params[:status].to_i)
      end

      row_id       = params.dig(@integration.type.downcase, :connection_warehouse_row_material_warehouse_id)
      finished_id  = params.dig(@integration.type.downcase, :connection_warehouse_finished_product_warehouse_id)
      stock_flow   = params.dig(@integration.type.downcase, :connection_warehouse_stock_flow)
      deliverynote_flow = params.dig(@integration.type.downcase, :connection_warehouse_deliverynote_flow)
      swiver_delivery_note = params.dig(@integration.type.downcase, :connection_warehouse_swiver_delivery_note)
      supplier_delivery_note = params.dig(@integration.type.downcase, :connection_warehouse_supplier_delivery_note)
      default_vat = params.dig(@integration.type.downcase, :connection_warehouse_default_vat)
      transaction_flow = params.dig(@integration.type.downcase, :connection_warehouse_transaction_flow)

      connection_warehouse = @integration.connection_warehouse || {}

      if row_id.present? || finished_id.present? || stock_flow.present? || swiver_delivery_note.present? || supplier_delivery_note.present? || default_vat.present? || transaction_flow.present?
        connection_warehouse['row_material_warehouse_id']      = row_id
        connection_warehouse['finished_product_warehouse_id']  = finished_id
        connection_warehouse['stock_flow']                     = ActiveModel::Type::Boolean.new.cast(stock_flow)
        connection_warehouse['deliverynote_flow']              = ActiveModel::Type::Boolean.new.cast(deliverynote_flow)
        connection_warehouse['swiver_delivery_note']           = ActiveModel::Type::Boolean.new.cast(swiver_delivery_note)
        connection_warehouse['supplier_delivery_note']         = ActiveModel::Type::Boolean.new.cast(supplier_delivery_note)
        connection_warehouse['default_vat']                    = default_vat
        connection_warehouse['transaction_flow']               = ActiveModel::Type::Boolean.new.cast(transaction_flow)
      end

      base_params[:connection_warehouse] = connection_warehouse
      base_params
    end
  end
end
