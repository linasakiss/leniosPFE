module Integrations
  module Swiver
    module Flows
      class SyncTransactionToSwiver < Base
        def sync(transaction_id)
          transaction = ::Transaction.find_by(id: transaction_id)
          return unless transaction

          product = Integrations::Swiver::Flows::SyncProduct.new(Apartment::Tenant.current).send_to_swiver(transaction.product)
          return unless product&.id

          case transaction.transaction_type
          when 'out'
            create_delivery_note(transaction)
          when 'in'
            create_supplier_delivery_note(transaction)
          else
            Rails.logger.info "Transaction type #{transaction.transaction_type} not handled for Swiver sync."
          end
        end

        def update_swiver_documents(transaction_id)
          transaction = ::Transaction.find_by(id: transaction_id)
          return unless transaction&.foreign_id

          payload = build_payload_for_transaction(transaction, supplier: transaction.transaction_type == 'in')
          Integrations::Swiver::Document.update(api_key, transaction.foreign_id, payload)
          Rails.logger.info "Updated Swiver document #{transaction.foreign_id} for transaction ##{transaction.id}"
        end

        private

        def create_delivery_note(transaction)
          draft = Integrations::Swiver::Document.create_draft(api_key, type: '5')
          return unless draft&.dig('id')

          payload = build_payload_for_transaction(transaction)
          Integrations::Swiver::Document.update(api_key, draft['id'], payload)

          transitioned = Integrations::Swiver::Document.change_state(api_key, draft['id'], transition: 'to_created')
          if transitioned&.reference
            transaction.update_columns(foreign_id: draft['id'], reference: transitioned.reference)
            Rails.logger.info "Synced OUT transaction ##{transaction.id} to Swiver, foreign_id: #{draft['id']}"
          else
            Rails.logger.error "Failed to create delivery note in Swiver for transaction ##{transaction.id}"
          end
        end

        def create_supplier_delivery_note(transaction)
          draft = Integrations::Swiver::Document.create_draft(api_key, type: '2')
          return unless draft&.dig('id')

          payload = build_payload_for_transaction(transaction, supplier: true)
          Integrations::Swiver::Document.update(api_key, draft['id'], payload)

          transitioned = Integrations::Swiver::Document.change_state(api_key, draft['id'], transition: 'to_created')

          if transitioned&.reference
            transaction.update_columns(foreign_id: draft['id'], reference: transitioned.reference)
            Rails.logger.info "Synced IN transaction ##{transaction.id} to Swiver, foreign_id: #{draft['id']}"
          else
            Rails.logger.error "Failed to create supplier delivery note in Swiver for transaction ##{transaction.id}"
          end
        end

        def build_payload_for_transaction(transaction, supplier: false)
          swiver_integration = self.swiver_integration  # from Base
          leanios_product = transaction.product
          return {} unless leanios_product&.foreign_id

          if supplier
            leanios_supplier = ::Supplier.find_by(id: swiver_integration.leanios_supplier)
            if leanios_supplier.nil?
              swiver_integration.create_and_sync_customer_and_supplier
              swiver_integration.reload
              leanios_supplier = ::Supplier.find_by(id: swiver_integration.leanios_supplier)
              return {} if leanios_supplier.nil?
            end
            contact = Integrations::Swiver::Supplier.find(api_key, leanios_supplier.foreign_id.to_i)
          else
            leanios_customer = ::Customer.find_by(id: swiver_integration.leanios_customer)
            if leanios_customer.nil?
              swiver_integration.create_and_sync_customer_and_supplier
              swiver_integration.reload
              leanios_customer = ::Customer.find_by(id: swiver_integration.leanios_customer)
              return {} if leanios_customer.nil?
            end
            contact = Integrations::Swiver::Customer.find(api_key, leanios_customer.foreign_id.to_i)
          end

          warehouse = ::Warehouse.find_by(id: transaction.warehouse_id)
          warehouse_url = Rails.application.routes.url_helpers.warehouse_path(warehouse) if warehouse

          {
            type: supplier ? 2 : 5,
            date: transaction.created_at.strftime('%Y-%m-%d'),
            currency: Company.find_by(subdomain: Apartment::Tenant.current)&.settings&.dig('default_currency') || 'TND',
            contact: contact.id,
            warehouse: (transaction.warehouse&.foreign_id.presence || swiver_integration.default_warehouse_id.to_s),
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
                qty: transaction.quantity,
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
                id: transaction.id,
                sku: transaction.uuid,
                idIntegration: swiver_integration.integration_id,
                url: warehouse_url,
                dateSync: Time.zone.now.strftime('%d/%m/%Y %H:%M')
              }
            ]
          }
        end
      end
    end
  end
end
