module Notify
  class CompanyInfo < ApplicationJob
    def initialize(current_company)
      super
      @current_company = current_company
    end

    def perform
      data = {
        current_company: @current_company,
        general: general_data,
        stock: stock_data,
        iot: iot_data,
        supply: supply_data,
        orders: order_data,
        productions: production_data
      }

      NotifyCompanyInfo.get_company_infos(data).deliver_now
    end

    private

    def get_weekly_details(model, additional_infos = {})
      {
        this_week: model.where('created_at >= ?', 7.days.ago).where(additional_infos).count,
        last_week: model.where(created_at: 2.weeks.ago...7.days.ago).where(additional_infos).count
      }
    end

    def general_data
      {
        users: get_weekly_details(User)
      }
    end

    def stock_data
      {
        warehouse: get_weekly_details(Warehouse),
        inbound_transactions: get_weekly_details(Transaction, transaction_type: :in),
        outbound_transactions: get_weekly_details(Transaction, transaction_type: :out)
      }
    end

    def iot_data
      {
        printers: get_weekly_details(Printer),
        scales: get_weekly_details(Scale),
        counters: get_weekly_details(Sensor, type: 'Counter'),
        sensors: get_weekly_details(Sensor, type: 'Sensor'),
        energy_sensors: get_weekly_details(Sensor, type: 'Energy'),
        flow_counters: get_weekly_details(Sensor, type: 'Flow')
      }
    end

    def supply_data
      {
        suppliers: get_weekly_details(Supplier)
      }
    end

    def order_data
      {
        orders: get_weekly_details(Order),
        customers: get_weekly_details(Customer)
      }
    end

    def production_data
      {
        areas: get_weekly_details(Area),
        machines: get_weekly_details(Machine),
        item_categories: get_weekly_details(ProductsCategory),
        final_products: get_weekly_details(Product, is_final_product: true),
        semi_finished_products: get_weekly_details(Product, is_semi_finished: true),
        components: get_weekly_details(Product, is_component: true),
        downtimes: get_weekly_details(Downtime),
        products: get_weekly_details(Product),
        productions: get_weekly_details(Production),
        pending_workorders: get_weekly_details(Workorder, status: 'pending'),
        production_workorders: get_weekly_details(Workorder, status: 'production'),
        completed_workorders: get_weekly_details(Workorder, status: 'completed')
      }
    end

    def max_attempts
      10
    end

    def enqueue(job)
      job.priority = 15
    end
  end
end
