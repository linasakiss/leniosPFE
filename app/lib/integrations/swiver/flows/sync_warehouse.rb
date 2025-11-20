module Integrations
  module Swiver
    module Flows
      class SyncWarehouse < Base
        def send_to_leanios(swiver_warehouses)
          swiver_warehouses.each do |sw|
            reference  = sw.reference.presence
            foreign_id = sw.id
            name       = sw.name

            leanios_wh = ::Warehouse.find_by(reference: reference)

            leanios_wh ||= ::Warehouse.find_by(foreign_id: foreign_id)

            if leanios_wh
              updates = {}
              updates[:foreign_id] = foreign_id if leanios_wh.foreign_id.blank?
              updates[:reference]  = reference  if leanios_wh.reference.blank?

              if updates.any?
                leanios_wh.update_columns(updates)
                Rails.logger.info "Updated Leanios warehouse #{leanios_wh.name}: #{updates.inspect}"
              else
                Rails.logger.info "Warehouse already synced: #{leanios_wh.name}"
              end
            else
              new_wh = ::Warehouse.create!(
                name: name,
                reference: reference,
                foreign_id: foreign_id,
                description: sw.address['address']
              )
              Rails.logger.info "Created new Leanios warehouse: #{new_wh.name}"
            end
          end
        end
      end
    end
  end
end
