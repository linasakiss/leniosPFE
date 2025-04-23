module Bi
  module Manufacturing
    class MachinesController < BiController
      include BiHelper

      def index
        @machines = Machine.undeleted_machine
        @machines_products_quantity = {}
        @machines_products_duration = {}
        @machines_products_labor_time = {}
        @machines_productions_quantity = {}
        @machine_downtimes = {}
        @machines.each do |machine|
          @machines_products_quantity[machine.name] = machine.productions.joins(:product).filtred_params(params).group('products.name').sum(:quantity)
          @machines_productions_quantity[machine.name] = machine.productions.joins(:product).filtred_params(params).sum(:quantity)
          @machines_products_duration[machine.name] = machine.productions.joins(:product).filtred_params(params).group('products.name').sum(:duration)
          @machines_products_labor_time[machine.name] = machine.productions.joins(:product).filtred_params(params).group('products.name').sum(:labor_time)
          @machine_downtimes[machine.name] = machine.downtimes.joins(:downtime_issue).filtred_params(params).group('downtime_issues.id').sum(:duration)
        end
        @machines_productions_quantity_percentage = hash_to_percentage(@machines_productions_quantity)
        @downtime_issues_mapping = DowntimeIssue.all.each_with_object({}) { |downtime_issue, hsh| hsh[downtime_issue.id] = downtime_issue.safe_name }
        @machines_mapping = Machine.undeleted_machine.each_with_object({}) { |machine, hsh| hsh[machine.name] = machine.id }
        @allocated_operators_duration = OperatorAllocation.where(absent: false).filtered_params(params).sum(:duration)
        query_compared_period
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
          @compared_machines_products_quantity[machine.name] = machine.productions.joins(:product).filtred_params(compared_params).group('products.name').sum(:quantity)
          @compared_machines_productions_quantity[machine.name] = machine.productions.joins(:product).filtred_params(compared_params).sum(:quantity)
          @compared_machines_products_duration[machine.name] = machine.productions.joins(:product).filtred_params(compared_params).group('products.name').sum(:duration)
          @compared_machines_products_labor_time[machine.name] = machine.productions.joins(:product).filtred_params(compared_params).group('products.name').sum(:labor_time)
          @compared_machine_downtimes[machine.name] = machine.downtimes.joins(:downtime_issue).filtred_params(compared_params).group('downtime_issues.id').sum(:duration)
        end
        @allocated_operators_duration = OperatorAllocation.where(absent: false).filtered_params(compared_params).sum(:duration)
      end

      def compared_params
        @compared_params ||= params.merge(since: params[:compared_since], till: params[:compared_till])
      end
    end
  end
end
