module Bi
  module Manufacturing
    class MachinesController < BiController
      def index
        @machines = Machine.all
        @machines_products_quantity = {}
        @machines_products_duration = {}
        @machines_products_labor_time = {}
        @machines.each do |machine|
          @machines_products_quantity[machine.name] = machine.productions.joins(:product).filtred_params(params).group('products.name').sum(:quantity)
          @machines_products_duration[machine.name] = machine.productions.joins(:product).filtred_params(params).group('products.name').sum(:duration)
          @machines_products_labor_time[machine.name] = machine.productions.joins(:product).filtred_params(params).group('products.name').sum(:labor_time)
        end
      end
    end
  end
end
