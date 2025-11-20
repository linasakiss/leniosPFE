module Integrations
  module Swiver
    module Flows
      class SyncProductionToSwiver < Base
        def sync_in_transaction(production_id)
          leanios_production = Production.find_by(id: production_id)
          return unless leanios_production

          in_tx = ::Transaction.find_by(
            transactionable_id: leanios_production.id,
            transactionable_type: 'Production',
            transaction_type: 'in'
          )
          return unless in_tx

          product = Integrations::Swiver::Flows::SyncProduct
                    .new(Apartment::Tenant.current)
                    .send_to_swiver(in_tx.product)

          return unless product&.id

          draft_in = Integrations::Swiver::Document.create_draft(api_key, { type: '2' })
          return unless draft_in.is_a?(Hash) && draft_in['id']

          payload = build_payload_for_in_transaction(leanios_production)
          Integrations::Swiver::Document.update(api_key, draft_in['id'], payload)

          transitioned_in = Integrations::Swiver::Document.change_state(api_key, draft_in['id'], { transition: 'to_created' })

          if transitioned_in.reference.present?
            in_tx.update_columns(foreign_id: draft_in['id'])
            leanios_production.update_columns(foreign_id: draft_in['id'])
            Rails.logger.info "Inbound sync successful: #{in_tx.foreign_id}"
          else
            Rails.logger.error "Inbound sync failed for production #{production_id}"
          end
        end

        def sync_out_transaction(production_id)
          leanios_production = Production.find_by(id: production_id)
          return unless leanios_production

          out_transactions = ::Transaction.where(
            transactionable_id: leanios_production.id,
            transactionable_type: 'Production',
            transaction_type: 'out'
          )
          return if out_transactions.blank?

          product_ids = out_transactions.pluck(:product_id).uniq.compact
          synced_products = []

          ::Product.where(id: product_ids).find_each do |product|
            synced_product = Integrations::Swiver::Flows::SyncProduct
                             .new(Apartment::Tenant.current)
                             .send_to_swiver(product)

            synced_products << synced_product if synced_product&.id
          end

          return if synced_products.size != product_ids.size

          draft_out = Integrations::Swiver::Document.create_draft(api_key, { type: '5' })
          return unless draft_out.is_a?(Hash) && draft_out['id']

          payload = build_payload_for_out_transactions(leanios_production)
          Integrations::Swiver::Document.update(api_key, draft_out['id'], payload)
          transitioned_out = Integrations::Swiver::Document.change_state(api_key, draft_out['id'], { transition: 'to_created' })

          if transitioned_out.reference.present?
            out_transactions.each do |transaction|
              transaction.update_columns(foreign_id: draft_out['id'])
              Rails.logger.info "Updated 'out' transaction for transitioned_out: #{transaction.foreign_id}"
            end
            leanios_production.update_column(:reference, draft_out['id'])
          else
            Rails.logger.error 'State change failed for transitioned_out in Swiver: No foreign_id found'
          end
        end

        def update_swiver_documents(production_id)
          leanios_production = Production.find_by(id: production_id)
          return unless leanios_production

          in_tx = ::Transaction.find_by(
            transactionable_id: leanios_production.id,
            transactionable_type: 'Production',
            transaction_type: 'in'
          )

          if in_tx&.foreign_id.present?
            payload_in = build_payload_for_in_transaction(leanios_production)
            Integrations::Swiver::Document.update(api_key, in_tx.foreign_id, payload_in)
            Rails.logger.info "Updated IN Swiver document #{in_tx.foreign_id} for Production ##{production_id}"
          end

          out_transactions = ::Transaction.where(
            transactionable_id: leanios_production.id,
            transactionable_type: 'Production',
            transaction_type: 'out'
          )

          return unless out_transactions.any? && leanios_production.reference.present?

          payload_out = build_payload_for_out_transactions(leanios_production)
          Integrations::Swiver::Document.update(api_key, leanios_production.reference, payload_out)
          Rails.logger.info "Updated OUT Swiver document #{leanios_production.reference} for Production ##{production_id}"
        end

        private

        def build_payload_for_in_transaction(leanios_production)
          in_tx = ::Transaction.find_by(transactionable_id: leanios_production.id, transactionable_type: 'Production', transaction_type: 'in')
          return {} unless in_tx&.product&.foreign_id

          leanios_product = in_tx.product
          leanios_supplier = ::Supplier.find_by(id: swiver_integration.leanios_supplier)
          if leanios_supplier.nil?
            swiver_integration.create_and_sync_customer_and_supplier
            swiver_integration.reload
            leanios_supplier = ::Supplier.find_by(id: swiver_integration.leanios_supplier)
            return {} if leanios_supplier.nil?
          end

          contact = Integrations::Swiver::Supplier.find(api_key, leanios_supplier.foreign_id.to_i)
          return {} if contact.nil?

          {
            type: 2,
            date: leanios_production.created_at.strftime('%Y-%m-%d'),
            currency: @company.settings['default_currency'] || 'TND',
            contact: contact.id,
            warehouse: (in_tx.warehouse&.foreign_id.presence || swiver_integration.default_warehouse_id.to_s),
            document_lines: [
              {
                type: 0,
                id: nil,
                inventory_qty: 0,
                product_description: nil,
                is_description_show: false,
                label: '',
                product_label: leanios_product.name,
                product: leanios_product.foreign_id,
                weight: 0,
                vat: 19,
                discount: 0,
                qty: in_tx.quantity,
                qty1: 1,
                qty2: 1,
                unit: swiver_integration.units[leanios_product.unit] || swiver_integration.units['pcs'],
                taxes: [],
                inventory: 1,
                product_inventory_extras: []
              }
            ],
            integrationData: [
              {
                id: leanios_production.id,
                sku: leanios_production.uuid,
                idIntegration: swiver_integration.integration_id,
                url: Rails.application.routes.url_helpers.production_path(leanios_production),
                dateSync: Time.zone.now.strftime('%d/%m/%Y %H:%M')
              }
            ]
          }
        end

        def build_payload_for_out_transactions(leanios_production)
          out_transactions = ::Transaction.where(
            transactionable_id: leanios_production.id,
            transactionable_type: 'Production',
            transaction_type: 'out'
          ).includes(:product)

          return {} if out_transactions.blank?

          leanios_customer = ::Customer.find_by(id: swiver_integration.leanios_customer)
          if leanios_customer.nil?
            swiver_integration.create_and_sync_customer_and_supplier
            swiver_integration.reload
            leanios_customer = ::Customer.find_by(id: swiver_integration.leanios_customer)
            return {} if leanios_customer.nil?
          end

          contact = Integrations::Swiver::Customer.find(api_key, leanios_customer.foreign_id.to_i)
          return {} if contact.nil?

          document_lines = out_transactions.map do |transaction|
            leanios_product = transaction.product
            next unless leanios_product&.foreign_id

            {
              type: 0,
              id: nil,
              inventory_qty: 0,
              product_description: nil,
              is_description_show: false,
              label: '',
              product_label: leanios_product.name,
              product: leanios_product.foreign_id,
              weight: 0,
              vat: 19,
              discount: 0,
              qty: transaction.quantity,
              qty1: 1,
              qty2: 1,
              unit: swiver_integration.units[leanios_product.unit] || swiver_integration.units['pcs'],
              taxes: [],
              inventory: 1,
              product_inventory_extras: []
            }
          end.compact

          return {} if document_lines.empty?

          {
            type: 5,
            date: leanios_production.created_at.strftime('%Y-%m-%d'),
            currency: @company.settings['default_currency'] || 'TND',
            contact: contact.id,
            warehouse: (out_transactions.first.warehouse&.foreign_id.presence || swiver_integration.default_warehouse_id.to_s),
            document_lines: document_lines,
            integrationData: [
              {
                id: leanios_production.id,
                sku: leanios_production.uuid,
                idIntegration: swiver_integration.integration_id,
                url: Rails.application.routes.url_helpers.production_path(leanios_production),
                dateSync: Time.zone.now.strftime('%d/%m/%Y %H:%M')
              }
            ]
          }
        end
      end
    end
  end
end
