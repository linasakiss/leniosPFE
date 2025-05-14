module Bi
  module Manufacturing
    class OeeController < BiController
      def index
        @machines = Machine.undeleted_machine.order(name: :asc).all
        @machine_performances = {}
        @machine_qualities = {}
        @machine_availabilities = {}
        @machine_oees = {}
        @areas = Area.includes(:machines).order(name: :asc).all

        @machines.each do |machine|
          oee = Oee::Calculation.new(@current_company, machine, params)
          @machine_performances[machine.name] = oee.performance
          @machine_qualities[machine.name] = oee.quality
          @machine_availabilities[machine.name] = oee.availability
          @machine_oees[machine.name] = oee.oee
          if @machine_oees[machine.name] > 100
            @machine_oees[machine.name] = 100
          end
        end
      end

      def oee_time
        @machines = Machine.undeleted_machine.order(name: :asc).all
        @machine_oees = {}

        @machines.each do |machine|
          oee = Oee::OeeTime.new(@current_company, machine, params)
          @machine_oees[machine.name] = oee.oee
        end
      end

      def oee_machine
        @machine = Machine.undeleted_machine.find(params[:id])
        @machine_shifts = {}
        @machine_products = {}
        Shift.undeleted_shift.each do |shift|
          oee = Oee::OeeTime.new(@current_company, @machine, params.merge(shift_id: shift.id))
          @machine_shifts[shift.name] = oee.oee
        end

        product_ids = @machine.productions.pluck(:product_id).uniq.compact
        Product.where(id: product_ids).each do |product|
          oee = Oee::OeeTime.new(@current_company, @machine, params.merge(product_id: product.id))
          @machine_products[product.name] = oee.oee
        end
      end
    end
  end
end
