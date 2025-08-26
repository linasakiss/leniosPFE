module Integrations
  module Swiver
    module Flows
      class SyncProduct < Base
        def send_to_swiver(leanios_product)
          if leanios_product.foreign_id
            product = Integrations::Swiver::Product.find(api_key, leanios_product.foreign_id)
            Rails.logger.info "Product already exists in Swiver: #{product.internal_ref || product.reference}"
            product
          else
            swiver_payload = build_swiver_payload(leanios_product)

            product = Integrations::Swiver::Product.create(api_key, swiver_payload)

            if product && !product.is_a?(Hash)
              leanios_product.update(reference: product.reference, foreign_id: product.id)
              Rails.logger.info "Product synced successfully with Swiver: #{product.reference}"
              product
            else
              Rails.logger.error "Failed to sync product with Swiver. Errors: #{product&.dig('errors')}"
              nil
            end
          end
        end

        private

        def build_swiver_payload(leanios_product)
          {
            name: leanios_product.name,
            enabled: true,
            unit: swiver_integration.units[leanios_product.unit] || swiver_integration.units['pcs'],
            bar_codes: [],
            allow_empty_stock: true,
            has_serial_number: false,
            model: 'materiel',
            vat: 225508,
            logistics_infos: [
              {
                warehouse: swiver_integration.default_warehouse_id,
                min_stock: leanios_product.stock_min,
                max_stock: leanios_product.stock_max,
                allow_alert: 'false'
              }
            ],
            integrationData: [
              {
                id: leanios_product.id,
                sku: leanios_product.uuid,
                idIntegration: swiver_integration.integration_id,
                url: Rails.application.routes.url_helpers.products_navigator_path(leanios_product),
                dateSync: Time.zone.now.strftime('%d/%m/%Y %H:%M')
              }
            ]
          }
        end
      end
    end
  end
end
