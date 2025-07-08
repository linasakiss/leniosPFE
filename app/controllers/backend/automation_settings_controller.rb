module Backend
  class AutomationSettingsController < BackendController
    before_action :check_admin_permissions!

    def index; end

    def update
      @current_company.update(company_params)
    end

    private

    def company_params
      params.require(:company).permit(
        :production_auto_sync_final_products_stock,
        :production_auto_sync_final_products_default_warehouse_id,
        :production_auto_sync_raw_material_default_warehouse_id,
        :production_auto_sync_raw_material_stock,
        :production_display_pending_orders_in_production_board,
        :add_default_warehouse_batch_transaction,
        :add_default_warehouse_batch_transaction_warehouse_id,
        :default_reusable_waste_warehouse_id,
        :default_warehouse_reusable_waste,
        :production_auto_sync_sub_productions_products_stock,
        :order_step_sync_based_on_workorder_status
        )
    end
  end
end
