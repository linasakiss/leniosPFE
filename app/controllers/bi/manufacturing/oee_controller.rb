module Bi
  module Manufacturing
    class OeeController < BiController
      def index
        selected_machine_ids = Array.wrap(params[:machine_ids]).reject(&:blank?)
        selected_area_id = params[:area_id].presence

        if selected_area_id
          area = Area.includes(:machines).find_by(id: selected_area_id)
          @areas = [area].compact
          @machines = if selected_machine_ids.any?
                        area.machines.undeleted_machine.where(id: selected_machine_ids)
                      else
                        area.machines.undeleted_machine.order(:sort)
                      end
        else
          @areas = Area.includes(:machines).order(name: :asc)
          @machines = Machine.undeleted_machine.order(:sort)
        end
        machine_ids = @machines.map(&:id)

        downtimes = Downtime.includes(:downtime_issue).where(micro: false, machine_id: machine_ids).filtred_params(@filter_params)
        productions = Production.where(machine_id: machine_ids).filtred_params(@filter_params)

        downtimes_by_machine = downtimes.group_by(&:machine_id)
        productions_by_machine = productions.group_by(&:machine_id)

        @machine_performances = {}
        @machine_qualities = {}
        @machine_availabilities = {}
        @machine_oees = {}

        @machines.each do |machine|
          oee = Oee::Calculation.new(@current_company, machine, params, downtimes: downtimes_by_machine[machine.id] || [], productions: productions_by_machine[machine.id] || [])
          @machine_performances[machine.name] = oee.performance
          @machine_qualities[machine.name] = oee.quality
          @machine_availabilities[machine.name] = oee.availability
          @machine_oees[machine.name] = [oee.oee, 100].min
        end
      end

      def oee_time
        @machines = Machine.undeleted_machine.order(:sort)
        @machine_oees = {}
        @machines.each do |machine|
          oee = Oee::OeeTime.new(@current_company, machine, params)
          @machine_oees[machine.name] = oee.oee
        end
      end

      def oee_operator
        @users = User.filtred_params(params).with_any_role(:production_admin, :production)
        @user_oees = {}

        @users.each do |user|
          oee = Oee::OeeTime.new(@current_company, nil, params.merge(user_id: user.id))
          @user_oees[user.full_name] = [oee.oee, oee.productions_druration, user.id]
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
