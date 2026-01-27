require 'will_paginate/array'

module Stock
  class WarehousesController < StockController
    def overview
      @warehouse_data = generate_warehouse_data
      displayed_steps = @current_company.production_display_pending_orders_in_production_board ? %w[pending production] : %w[production]
      workorders = Workorder.includes({ order: :customer }, :machine, :user, :product).where(machine_id: nil)
      @open_workorders = workorders.where(orders: { step: displayed_steps }).order('orders.duedate').external.where.not(status: 4).where(status: 0)
      @product_categories_for_filter = ProductCategory.joins(products_categories: :product).joins('INNER JOIN warehouses_products wp ON wp.product_id = products.id').distinct.order(:name)
      @products_for_filter = Product.joins(:warehouses_products).where('warehouses_products.quantity > 0')
      @products_for_filter = @products_for_filter.joins(:products_categories).where(products_categories: { product_category_uuid: params[:product_category_id] }) if params[:product_category_id].present?
      @products_for_filter = @products_for_filter.distinct.order(:name)
    end

    def generate_warehouse_data
      @warehouses = Warehouse.undeleted_warehouse.where('parent_id IS NULL OR parent_id IN (SELECT id FROM warehouses WHERE deleted = true)').filtred_params(params).includes({ warehouses_products: :product }, warehouse_areas: { warehouses_products: :product }).order(id: :asc)
      @warehouses.map do |warehouse|
        warehouses_products = warehouse_warehouses_products(warehouse)
        {
          warehouse: warehouse,
          is_warehouse_area: warehouse.warehouse_areas.any?,
          products: fetch_products_with_alerts(warehouses_products),
          alert_counts: count_alerts(warehouses_products)
        }
      end
    end

    def warehouse_warehouses_products(warehouse)
      if warehouse.warehouse_areas.any?
        warehouse.warehouse_areas.flat_map(&:warehouses_products)
      else
        warehouse.warehouses_products.filtred_params(params)
      end
    end

    def fetch_products_with_alerts(warehouses_products)
      product_quantities = warehouses_products.group_by(&:product).transform_values do |wps|
        wps.sum(&:quantity)
      end

      product_quantities.select { |_product, total_quantity| total_quantity.positive? }.map do |product, total_quantity|
        {
          product_name: product.name,
          quantity: total_quantity,
          stock_max_alert: product.stock_max.positive? ? warehouses_products.any? { |wp| wp.product_id == product.id && wp.stock_max_alert_exists } : false,
          stock_min_alert: product.stock_min.positive? ? warehouses_products.any? { |wp| wp.product_id == product.id && wp.stock_min_alert_exists } : false,
          dlc_alert: product.lead_time.positive? ? warehouses_products.any? { |wp| wp.product_id == product.id && wp.dlc_alert_exists } : false
        }
      end
    end

    def count_alerts(warehouses_products)
      min_max_count = warehouses_products.sum { |wp| wp.stock_max_alert_exists ? 1 : 0 } +
                      warehouses_products.sum { |wp| wp.stock_min_alert_exists ? 1 : 0 }

      dlc_count = warehouses_products.sum { |wp| wp.dlc_alert_exists ? 1 : 0 }
      recheck_count = warehouses_products.first&.warehouse&.recheck_transactions&.count || 0

      {
        min_max_alerts_count: min_max_count,
        dlc_alerts_count: dlc_count,
        recheck_alerts_count: recheck_count,
        alert_count: min_max_count + dlc_count + recheck_count
      }
    end

    def alerts
      @warehouse = Warehouse.undeleted_warehouse.find(params[:warehouse_id])
      @min_max_warehouses_products = @warehouse.warehouses_products.where('warehouses_products.stock_max_alert_exists = ? OR warehouses_products.stock_min_alert_exists = ?', true, true).includes(:product).order(quantity: :desc).paginate(per_page: 100, page: params[:page])
      dlc_batches = @warehouse.transactions.includes(:batch, :product).select { |tr| tr.batch.present? && tr.batch.quantity.positive? && tr.warehouse.warehouses_products.find_by(product: tr.product)&.quantity&.positive? && tr.batch.expiration_date.present? && tr.batch.expiration_date <= Time.zone.now + tr.product.lead_time.months }.map(&:batch).uniq

      case params[:filter]
      when 'expired'
        dlc_batches = dlc_batches.select { |batch| batch.expiration_date < Time.current }
      when 'not_expired'
        dlc_batches = dlc_batches.select { |batch| batch.expiration_date >= Time.current }
      end
      dlc_batches = dlc_batches.group_by(&:product_id).transform_values { |batches| batches.sort_by(&:expiration_date) }
      dlc_batches = dlc_batches.values.flatten
      @dlc_batches = dlc_batches.paginate(per_page: 100, page: params[:page])
      @recheck_transactions = @warehouse.recheck_transactions.paginate(page: params[:page], per_page: 20)

      render 'stock/warehouses/warehouses_alerts/alerts'
    end

    def next_quality_check
      @selected_months = Array(params[:months]).reject(&:blank?).map(&:to_i).select { |m| m.between?(1, 12) }

      @transactions = Transaction.includes(:product, :batch, :warehouse, :transactorable).where.not(next_quality_check_date: nil).order(:next_quality_check_date)
      if @selected_months.any?
        year = Time.zone.today.year
        date_ranges = @selected_months.map do |month|
          start_date = Date.new(year, month, 1)
          start_date..start_date.end_of_month
        end
        @transactions = @transactions.where(next_quality_check_date: date_ranges)
      end
      @transactions = @transactions.where.not('(next_quality_check_date < :today AND quality_check_validated IS NOT NULL) OR next_quality_check_date IS NULL', today: Time.zone.today)

      @transaction_info = {}
      @transactions.each do |tx|
        user = tx.transactorable_type == 'User' ? tx.transactorable : nil
        @transaction_info[tx.id] = {
          user: user,
          warehouse: tx.warehouse,
          batch: tx.batch,
          product: tx.product
        }
      end
    end

    def stock_alerts
      @warehouse = Warehouse.find(params[:id])

      @min_max_warehouses_products = @warehouse.min_max_alerts.paginate(page: params[:page], per_page: 20)
      @dlc_batches = @warehouse.dlc_batches.paginate(page: params[:page], per_page: 20)
      @recheck_transactions = @warehouse.recheck_transactions.paginate(page: params[:page], per_page: 20)
    end

    def generate_xlsx_csv
      @warehouses_products = WarehousesProduct.includes(:product, :warehouse).where('quantity > 0').order(warehouse_id: :asc).all

      respond_to do |format|
        format.xlsx { render xlsx: 'generate_xlsx_csv', filename: "Inventory-#{Time.zone.now.strftime('%Y-%m-%d_%H-%M')}" }
        format.csv { render csv: @warehouses_products, filename: "Inventory-#{Time.zone.now.strftime('%Y-%m-%d_%H-%M')}" }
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
