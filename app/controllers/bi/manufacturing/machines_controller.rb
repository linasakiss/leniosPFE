module Bi
  module Manufacturing
    class MachinesController < BiController
      include BiHelper

      def index
        @machines = Machine.undeleted_machine.includes(:downtimes, :productions)
        @machines_products_quantity = {}
        @machines_products_duration = {}
        @machines_products_labor_time = {}
        @machines_productions_quantity = {}
        @machine_downtimes = {}
        @machines.each do |machine|
          load_machine_production_data(machine, params, :normal)
        end
        @machines_productions_quantity_percentage = hash_to_percentage(@machines_productions_quantity)
        @downtime_issues_mapping = DowntimeIssue.all.each_with_object({}) { |downtime_issue, hsh| hsh[downtime_issue.id] = downtime_issue.safe_name }
        @machines_mapping = Machine.undeleted_machine.each_with_object({}) { |machine, hsh| hsh[machine.name] = machine.id }
        @allocated_operators_duration = OperatorAllocation.where(absent: false).filtered_params(params).sum(:duration)
        query_compared_period
      end

      def machines_pdf
        # Initialize the same data as in `index`
        @machines = Machine.undeleted_machine.includes(:downtimes, :productions)
        @machines_products_quantity = {}
        @machines_products_duration = {}
        @machines_products_labor_time = {}
        @machines_productions_quantity = {}
        @machine_downtimes = {}

        @machines.each do |machine|
          load_machine_production_data(machine, params, :normal)
        end

        @machines_productions_quantity_percentage = hash_to_percentage(@machines_productions_quantity)
        @allocated_operators_duration = OperatorAllocation.where(absent: false).filtered_params(params).sum(:duration)

        # Now pass everything to the PDF
        pdf = MachinesPdf.new(
          current_company: current_company,
          machines: @machines,
          machines_products_quantity: @machines_products_quantity,
          machines_products_duration: @machines_products_duration,
          machines_products_labor_time: @machines_products_labor_time,
          machine_downtimes: @machine_downtimes,
          machines_productions_quantity_percentage: @machines_productions_quantity_percentage,
          allocated_operators_duration: @allocated_operators_duration,
          since_date: params[:since],
          till_date: params[:till]
        )

        send_data pdf.render, filename: "machines_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.pdf", type: 'application/pdf', disposition: 'inline'
      end

      def downtimes
        @downtimes = Downtime.normal_downtime.includes(:machine, :user, :downtime_issue).where(downtime_issue_id: params[:downtime_issue_id], machine_id: params[:machine_id]).filtred_params(params)
      end

      def productions
        @machine = Machine.find_by(name: params[:bi_machine_name])
        @machine_productions = Production.joins(:product).filtred_params(params).where(machine_id: @machine.id)
      end

      private

      def query_compared_period
        @compared_machines_products_quantity = {}
        @compared_machines_products_duration = {}
        @compared_machines_products_labor_time = {}
        @compared_machines_productions_quantity = {}
        @compared_machine_downtimes = {}
        return if params[:compared_since].blank? || params[:compared_till].blank?

        @machines.each do |machine|
          load_machine_production_data(machine, compared_params, :compared)
        end
        @allocated_operators_duration = OperatorAllocation.where(absent: false).filtered_params(compared_params).sum(:duration)
      end

      def load_machine_production_data(machine, filter_params, context = :normal)
        quantity_key        = context == :normal ? @machines_products_quantity        : @compared_machines_products_quantity
        duration_key        = context == :normal ? @machines_products_duration        : @compared_machines_products_duration
        labor_time_key      = context == :normal ? @machines_products_labor_time      : @compared_machines_products_labor_time
        total_quantity_key  = context == :normal ? @machines_productions_quantity     : @compared_machines_productions_quantity
        downtime_key        = context == :normal ? @machine_downtimes                 : @compared_machine_downtimes

        productions = machine.productions.joins(:product).filtred_params(filter_params)
        downtimes   = machine.downtimes.joins(:downtime_issue).filtred_params(filter_params)

        quantity_key[machine.name]       = productions.group('products.name').sum(:quantity)
        duration_key[machine.name]       = productions.group('products.name').sum(:duration)
        labor_time_key[machine.name]     = productions.group('products.name').sum(:labor_time)
        total_quantity_key[machine.name] = productions.sum(:quantity)
        downtime_key[machine.name]       = downtimes.group('downtime_issues.id').sum(:duration)
      end

      def compared_params
        @compared_params ||= params.merge(since: params[:compared_since], till: params[:compared_till])
      end
    end
  end
end
