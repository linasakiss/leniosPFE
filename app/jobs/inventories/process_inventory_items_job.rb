module Inventories
  class ProcessInventoryItemsJob
    def initialize(subdomain, inventory_id)
      @subdomain = subdomain
      @inventory_id = inventory_id
    end

    def perform
      Apartment::Tenant.switch(@subdomain) do
        inventory = Inventory.find(@inventory_id)
        if inventory.process_inventory_items
          flash_message = inventory.sync_stock ? I18n.t('backend.integrations.execute_action.notice_sync') : I18n.t('stock.inventories.confirm.notice')
          Turbo::StreamsChannel.broadcast_update_to("#{current_company.subdomain}/inventory_#{inventory.id}_processing", target: 'flash', partial: 'stock/inventories/inventory_details', locals: { flash_message: flash_message, flash_type: I18n.t('backend.integrations.execute_action.notice'), inventory: inventory })
        else
          Turbo::StreamsChannel.broadcast_update_to("#{current_company.subdomain}/inventory_#{inventory.id}_processing", target: 'flash', partial: 'stock/inventories/inventory_details', locals: { flash_message: I18n.t('backend.integrations.execute_action.alert'), flash_type: I18n.t('backend.integrations.execute_action.alert'), inventory: inventory })
        end
      end
    end

    def current_company
      Company.find_by(subdomain: Apartment::Tenant.current)
    end

    def max_attempts
      5
    end

    def queue_name
      'PRODUCTION_WORKORDERS_STOCK' # to be changed later
    end

    def enqueue(job)
      job.priority = 3
    end
  end
end
