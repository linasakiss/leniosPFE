class SyncManufacturingOrdersJob
  queue_as :default

  def initialize(subdomain)
    @subdomain = subdomain
    @company = Company.find_by(subdomain: @subdomain)
  end

  def perform
    Apartment::Tenant.switch(@subdomain) do
      if Integrations::Odoo::Flows::SyncManufacturingOrders.new(@company).call
        Turbo::StreamsChannel.broadcast_update_to('sync_manfacturing_orders', target: 'flash', partial: 'partials/flash', locals: { msg: I18n.t('backend.integrations.execute_action.notice_sync'), flash: I18n.t('backend.integrations.execute_action.notice') })
      else
        Turbo::StreamsChannel.broadcast_update_to('sync_manfacturing_orders', target: 'flash', partial: 'partials/flash', locals: { msg: I18n.t('backend.integrations.execute_action.alert'), flash: I18n.t('backend.integrations.execute_action.alert') })
      end
    end
  end

  def max_attempts
    5
  end

  def queue_name
    'SYNC_MANUFACTURING_ORDERS'
  end

  def enqueue(job)
    job.priority = 4
  end
end
