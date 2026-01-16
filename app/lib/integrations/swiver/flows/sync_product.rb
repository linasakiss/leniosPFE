module Integrations
  module Swiver
    module Flows
      class SyncProduct < Base
        def call
          ::Product.where(foreign_id: nil).find_each do |leanios_product|
            send_to_swiver(leanios_product)
          end
          true
        end

        def send_to_swiver(leanios_product)
          existing_product = nil

          if leanios_product.reference.present?
            begin
              existing_product   = Integrations::Swiver::Product.find_by(api_key, manufacturer_ref: leanios_product.reference)
              existing_product ||= Integrations::Swiver::Product.find_by(api_key, internal_ref: leanios_product.reference)
              existing_product ||= Integrations::Swiver::Product.find_by(api_key, reference: leanios_product.reference)
            rescue StandardError
              existing_product = nil
            end
          elsif leanios_product.foreign_id.present?
            begin
              existing_product = Integrations::Swiver::Product.find(api_key, leanios_product.foreign_id)
            rescue StandardError
              existing_product = nil
            end
          end

          if existing_product
            updates = {}

            if leanios_product.foreign_id.blank?
              updates[:foreign_id] = existing_product.id
            end

            if leanios_product.reference.blank?
              updates[:reference] =
                existing_product.manufacturer_ref.presence ||
                existing_product.internal_ref.presence ||
                existing_product.reference
            end

            if existing_product.manufacturer_ref.present?
              internal_ref = existing_product.internal_ref.presence
              if internal_ref.present? &&
                 (leanios_product.customer_reference.blank? ||
                  leanios_product.customer_reference != internal_ref)
                updates[:customer_reference] = internal_ref
              end
            end

            if updates.any?
              PaperTrail.request(whodunnit: 'swiver integration (sync product)') do
                leanios_product.update!(updates)
              end

              Rails.logger.info " Updated Product #{leanios_product.name} with #{updates.inspect}"
            end

            product_ref =
              existing_product.manufacturer_ref.presence ||
              existing_product.internal_ref.presence ||
              existing_product.reference

            Rails.logger.info "Product already exists in Swiver: #{product_ref}"

            existing_product
          else
            swiver_payload = build_swiver_payload(leanios_product)
            product = Integrations::Swiver::Product.create(api_key, swiver_payload)

            if product && !product.is_a?(Hash)
              leanios_product.update(
                reference: product.manufacturer_ref.presence || product.internal_ref.presence || product.reference,
                foreign_id: product.id
              )
              if product.manufacturer_ref.present?
                internal_ref = product.internal_ref.presence
                if internal_ref.present? &&
                   (leanios_product.customer_reference.blank? ||
                    leanios_product.customer_reference != internal_ref)
                  leanios_product.update(customer_reference: internal_ref)
                end
              end
              Rails.logger.info "Product synced successfully with Swiver: #{product.manufacturer_ref.presence || product.internal_ref.presence || product.reference}"
              product
            else
              Rails.logger.error "Failed to sync product with Swiver. Errors: #{product&.dig('errors')}"
              nil
            end
          end
        end

        private

        def build_swiver_payload(leanios_product)
          vats = Integrations::Swiver::Vat.all(api_key)
          sell_price = leanios_product.prices.find_by(price_type: '1')
          vat_id = swiver_integration.connection_warehouse['default_vat'].presence || vats.first&.id

          payload = {
            name: leanios_product.name,
            enabled: true,
            unit: swiver_integration.units[leanios_product.unit] || swiver_integration.units['pcs'],
            bar_codes: [],
            allow_empty_stock: true,
            has_serial_number: false,
            model: 'materiel',
            vat: vat_id,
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

          if leanios_product.reference.present? && leanios_product.customer_reference.present?
            payload[:manufacturer_ref] = leanios_product.reference
            payload[:internal_ref]     = leanios_product.customer_reference
          elsif leanios_product.reference.present?
            payload[:internal_ref] = leanios_product.reference
          end
          category = leanios_product.product_categories.first
          payload[:category] = category.reference if category&.reference.present?

          payload[:unit_price] = sell_price.amount if sell_price.present?
          payload
        end
      end
    end
  end
end
