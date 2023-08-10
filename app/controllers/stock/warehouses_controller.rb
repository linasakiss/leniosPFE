module Stock
  class WarehousesController < StockController
    def overview
      @warehouses = Warehouse.undeleted_warehouse.where(parent_id: nil).filtred_params(params).order(id: :asc)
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
