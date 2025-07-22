module Bi
  module Manufacturing
    class OperationsController < BiController
      def index
        @machines = Machine.undeleted_machine.includes(operations_machines: { operation: :productions })

        @charts_data = @machines.each_with_object({}) do |machine, data|
          machine_data = {
            operations: [],
            quantity_chart: [],
            duration_chart: [],
            total_quantity: 0,
            total_duration: 0
          }

          machine.operations_machines.each do |operation_machine|
            operation = operation_machine.operation
            filtered_productions = Production.filtred_params(params).where(operation_id: operation.id)

            quantity_sum = filtered_productions.sum(:quantity)
            duration_sum = filtered_productions.sum(:duration)

            machine_data[:operations] << {
              operation: operation,
              quantity_sum: quantity_sum,
              duration_sum: duration_sum
            }

            machine_data[:quantity_chart] << [operation.name, quantity_sum]
            machine_data[:duration_chart] << [operation.name, duration_sum]

            machine_data[:total_quantity] += quantity_sum
            machine_data[:total_duration] += duration_sum
          end

          data[machine.id] = machine_data
        end
      end

      def operation_productions
        @operation = Operation.find(params[:operation_id])
        @productions = @operation.productions.filtred_params(params)
      end

      def export_xlsx
        machines = Machine.undeleted_machine.includes(operations_machines: { operation: :productions })
        charts_data = machines.each_with_object({}) do |machine, data|
          machine_data = {
            operations: [],
            quantity_chart: [],
            duration_chart: [],
            total_quantity: 0,
            total_duration: 0
          }

          machine.operations_machines.each do |operation_machine|
            operation = operation_machine.operation
            filtered_productions = Production.filtred_params(params).where(operation_id: operation.id)

            quantity_sum = filtered_productions.sum(:quantity)
            duration_sum = filtered_productions.sum(:duration)

            machine_data[:operations] << {
              operation: operation,
              quantity_sum: quantity_sum,
              duration_sum: duration_sum
            }

            machine_data[:quantity_chart] << [operation.name, quantity_sum]
            machine_data[:duration_chart] << [operation.name, duration_sum]

            machine_data[:total_quantity] += quantity_sum
            machine_data[:total_duration] += duration_sum
          end

          data[machine.id] = machine_data
        end

        xlsx = OperationsXlsx.new(charts_data, machines)
        send_data xlsx.generate,
                  filename: "operations_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.xlsx",
                  type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                  disposition: 'attachment'
      end
    end
  end
end
