module Bi
  module Manufacturing
    class OeeController < BiController
      def index
        selected_machine_ids = Array.wrap(params[:machine_ids]).reject(&:blank?)
        selected_area_id = params[:area_id].presence

        if selected_area_id
          # Machines filtrées dans une zone spécifique
          area = Area.includes(:machines).find_by(id: selected_area_id)
          @areas = [area].compact
          @machines = if selected_machine_ids.any?
                        area.machines.undeleted_machine.where(id: selected_machine_ids)
                      else
                        area.machines.undeleted_machine.order(name: :asc)
                      end
        else
          # Aucun filtre par zone => on affiche toutes les zones et toutes les machines
          @areas = Area.includes(:machines).order(name: :asc)
          @machines = Machine.undeleted_machine.order(name: :asc)
        end

        @machine_performances = {}
        @machine_qualities = {}
        @machine_availabilities = {}
        @machine_oees = {}

        @machines.each do |machine|
          oee = Oee::Calculation.new(@current_company, machine, params)
          @machine_performances[machine.name] = oee.performance
          @machine_qualities[machine.name] = oee.quality
          @machine_availabilities[machine.name] = oee.availability
          @machine_oees[machine.name] = [oee.oee, 100].min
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
