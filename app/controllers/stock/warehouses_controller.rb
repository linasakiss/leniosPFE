require 'will_paginate/array'

module Stock
  class WarehousesController < StockController
    def overview
      @warehouses = Warehouse.undeleted_warehouse.where(parent_id: nil).filtred_params(params).order(id: :asc).includes(:warehouses_products)
      displayed_steps = @current_company.production_display_pending_orders_in_production_board ? %w[pending production] : %w[production]
      workorders = Workorder.includes({ order: :customer }, :machine, :user, :product).where(machine_id: nil)
      @open_workorders = workorders.where(orders: { step: displayed_steps }).order('orders.duedate').external.where.not(status: 4).where(status: 0)
    end

    def alerts
      @warehouse = Warehouse.undeleted_warehouse.find(params[:warehouse_id])
      @min_max_warehouses_products = @warehouse.warehouses_products.where('warehouses_products.stock_max_alert_exists = ? OR warehouses_products.stock_min_alert_exists = ?', true, true).includes(:product).order(quantity: :desc).paginate(per_page: 100, page: params[:page])
      dlc_batches = @warehouse.transactions.select { |tr| tr.batch.present? && tr.batch.quantity.positive? && tr.warehouse.warehouses_products.find_by(product: tr.product).quantity.positive? && tr.batch.expiration_date.present? && tr.batch.expiration_date <= Time.zone.now + tr.product.lead_time.months }.map(&:batch).uniq
      case params[:filter]
      when 'expired'
        dlc_batches = dlc_batches.select { |batch| batch.expiration_date < Time.current }
      when 'not_expired'
        dlc_batches = dlc_batches.select { |batch| batch.expiration_date >= Time.current }
      end
      dlc_batches = dlc_batches.group_by(&:product_id).transform_values { |batches| batches.sort_by(&:expiration_date) }
      dlc_batches = dlc_batches.values.flatten
      @dlc_batches = dlc_batches.paginate(per_page: 100, page: params[:page])

      render 'stock/warehouses/warehouses_alerts/alerts'
    end

    def generate_xlsx_csv
      @warehouses_products = WarehousesProduct.includes(:product, :warehouse).where('quantity > 0').order(warehouse_id: :asc).all

      respond_to do |format|
        format.xlsx { render xlsx: @warehouses_products, filename: "Inventory-#{Time.zone.now}" }
        format.csv { render csv: @warehouses_products, filename: "Inventory-#{Time.zone.now}" }
      end
    end

    def generate_pdf
      file_name = "Inventory-#{Time.zone.now}.pdf"
      pdf = WarehouseQuantityPdf.new(@current_company)
      send_data pdf.render,
                filename: file_name,
                type: 'application/pdf',
                disposition: 'inline'
    end
  end
end
