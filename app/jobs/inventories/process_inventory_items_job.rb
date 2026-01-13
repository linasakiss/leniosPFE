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
          Turbo::StreamsChannel.broadcast_update_to("inventory_#{inventory.id}_processing", target: 'flash', partial: 'partials/flash', locals: { msg: I18n.t('backend.integrations.execute_action.notice_sync'), flash: I18n.t('backend.integrations.execute_action.notice', inventory: inventory) })
        else
          Turbo::StreamsChannel.broadcast_update_to("inventory_#{inventory.id}_processing", target: 'flash', partial: 'partials/flash', locals: { msg: I18n.t('backend.integrations.execute_action.alert'), flash: I18n.t('backend.integrations.execute_action.alert', inventory: inventory) })
        end
      end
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
