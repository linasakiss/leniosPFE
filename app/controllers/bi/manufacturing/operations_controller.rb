module Bi
  module Manufacturing
    class OperationsController < BiController
      def index
        @machines = Machine.undeleted_machine.includes(operations_machines: { operation: :productions })
        @charts_data = {}
        @operations_quantities = {}
        @total_quantities = {}

        @machines.each do |machine|
          total_quantity = 0
          @operations_quantities[machine.id] = []

          @charts_data[machine.id] = machine.operations_machines.map do |operation_machine|
            operation = operation_machine.operation
            filtered_productions = Production.filtred_params(params).where(operation_id: operation.id)
            quantity_sum = filtered_productions.sum(:quantity)
            total_quantity += quantity_sum
            @operations_quantities[machine.id] << { operation: operation, quantity_sum: quantity_sum }
            [operation.name, quantity_sum]
          end.to_h

          @total_quantities[machine.id] = total_quantity
        end
      end

      def operation_productions
        @operation = Operation.find(params[:operation_id])
        @productions = @operation.productions.filtred_params(params)
      end
    end
  end
end
