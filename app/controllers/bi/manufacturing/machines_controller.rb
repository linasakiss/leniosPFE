module Bi
  module Manufacturing
    class MachinesController < BiController
      include BiHelper

      def index
        @machines = Machine.all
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
        @machines_mapping = Machine.all.each_with_object({}) { |machine, hsh| hsh[machine.name] = machine.id }
      end

      def downtimes
        @downtimes = Downtime.includes(:machine, :user, :downtime_issue).where(downtime_issue_id: params[:downtime_issue_id], machine_id: params[:machine_id]).filtred_params(params)
      end
    end
  end
end
