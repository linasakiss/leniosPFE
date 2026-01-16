class SyncFinishedProductsWithBomJob
  def initialize(subdomain)
    @subdomain = subdomain
    @company = Company.find_by(subdomain: @subdomain)
  end

  def perform
    Apartment::Tenant.switch(@subdomain) do
      if Integrations::Odoo::Flows::SyncFinishedProductsWithBom.new(@company).call
        Turbo::StreamsChannel.broadcast_update_to('sync_finished_products_with_boms', target: 'flash', partial: 'partials/flash', locals: { flash_message: I18n.t('backend.integrations.execute_action.notice_sync'), flash_type: I18n.t('backend.integrations.execute_action.notice') })
      else
        Turbo::StreamsChannel.broadcast_update_to('sync_finished_products_with_boms', target: 'flash', partial: 'partials/flash', locals: { flash_message: I18n.t('backend.integrations.execute_action.alert'), flash_type: I18n.t('backend.integrations.execute_action.alert') })
      end
    end
  end

  def max_attempts
    5
  end

  def queue_name
    'Sync_Finished_Products_With_Bom'
  end

  def enqueue(job)
    job.priority = 4
  end
end
