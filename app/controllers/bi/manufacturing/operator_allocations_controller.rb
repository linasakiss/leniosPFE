module Bi
  module Manufacturing
    class OperatorAllocationsController < BiController
      def index
        filtered_operator_allocations = OperatorAllocation.filtered_params(params)

        @machines_with_allocations = Machine.undeleted_machine.includes(:area, operator_allocations_machines: { operator_allocation: :operator }).where(operator_allocations: { id: filtered_operator_allocations }).group_by(&:area).transform_values do |machines|
          machines.map do |machine|
            machine_data = {
              machine: machine,
              operator_allocations: machine.operator_allocations_machines.map do |oam|
                allocation = oam.operator_allocation
                {
                  operator: allocation.operator,
                  total_duration: allocation.duration || 0,
                  absent_duration: allocation.absent ? allocation.duration || 0 : 0
                }
              end
            }

            grouped_allocations = machine_data[:operator_allocations].group_by { |data| data[:operator] }
            machine_data[:operator_allocations] = grouped_allocations.transform_values do |allocations|
              {
                total_duration: allocations.sum { |a| a[:total_duration] },
                absent_duration: allocations.sum { |a| a[:absent_duration] }
              }
            end
            machine_data
          end
        end
      end

      def pdf
        filtered_operator_allocations = OperatorAllocation.filtered_params(params)

        machines_with_allocations = Machine.undeleted_machine
                                           .includes(:area, operator_allocations_machines: { operator_allocation: :operator })
                                           .where(operator_allocations: { id: filtered_operator_allocations })
                                           .group_by(&:area)
                                           .transform_values do |machines|
          machines.map do |machine|
            machine_data = {
              machine: machine,
              operator_allocations: machine.operator_allocations_machines.map do |oam|
                allocation = oam.operator_allocation
                {
                  operator: allocation.operator,
                  total_duration: allocation.duration || 0,
                  absent_duration: allocation.absent ? allocation.duration || 0 : 0
                }
              end
            }

            grouped_allocations = machine_data[:operator_allocations].group_by { |data| data[:operator] }
            machine_data[:operator_allocations] = grouped_allocations.transform_values do |allocations|
              {
                total_duration: allocations.sum { |a| a[:total_duration] },
                absent_duration: allocations.sum { |a| a[:absent_duration] }
              }
            end
            machine_data
          end
        end

        @current_company = Company.first # or current_user.company

        pdf = OperatorsPdf.new(machines_with_allocations, view_context, @current_company)

        filename = "#{[
          @current_company&.name&.parameterize,
          'operator_allocations',
          ("from-#{params[:since]}" if params[:since].present?),
          ("to-#{params[:till]}" if params[:till].present?)
        ].compact.join('_')}.pdf"

        send_data pdf.render, filename: filename, type: 'application/pdf', disposition: 'inline'
      end

      def export_xlsx
        filtered_operator_allocations = OperatorAllocation.filtered_params(params)

        machines_with_allocations = Machine.undeleted_machine
                                           .includes(:area, operator_allocations_machines: { operator_allocation: :operator })
                                           .where(operator_allocations: { id: filtered_operator_allocations })
                                           .group_by(&:area)
                                           .transform_values do |machines|
          machines.map do |machine|
            machine_data = {
              machine: machine,
              operator_allocations: machine.operator_allocations_machines.map do |oam|
                allocation = oam.operator_allocation
                {
                  operator: allocation.operator,
                  total_duration: allocation.duration || 0,
                  absent_duration: allocation.absent ? allocation.duration || 0 : 0
                }
              end
            }

            grouped_allocations = machine_data[:operator_allocations].group_by { |data| data[:operator] }
            machine_data[:operator_allocations] = grouped_allocations.transform_values do |allocations|
              {
                total_duration: allocations.sum { |a| a[:total_duration] },
                absent_duration: allocations.sum { |a| a[:absent_duration] }
              }
            end
            machine_data
          end
        end

        @current_company = Company.first # or current_user.company

        xlsx = OperatorsXlsx.new(machines_with_allocations, @current_company)

        filename = "#{[
          @current_company&.name&.parameterize,
          'operator_allocations',
          ("from-#{params[:since]}" if params[:since].present?),
          ("to-#{params[:till]}" if params[:till].present?)
        ].compact.join('_')}.xlsx"

        send_data xlsx.generate, filename: filename, type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', disposition: 'attachment'
      end

      def operator_allocation
        @operator = Operator.where(operators: { deleted: false }).find(params[:operator_id])
        @allocations = OperatorAllocation.includes(:operator_allocations_machines, :operator).where(operator_allocations_machines: { machine_id: params[:machine_id] }).where(operator_id: @operator.id).references(:operator_allocations_machines).filtered_params(params).order(from: :desc).paginate(page: params[:page], per_page: 5)

        @productions = Production.where(shift_id: @allocations.map(&:shift_id)).where('date BETWEEN ? AND ?', @allocations.minimum(:from), @allocations.maximum(:to))
      end

      def charts
        allocations = OperatorAllocation.includes(:operator).filtered_params(params)
        allocations_by_operator = allocations.group_by(&:operator_id)

        @operator_status_by_day = operator_status_by_day
        @presence_data, @presence_pie_data, @absence_pie_data, @presence_rate_data, @daily_presence_chart_data = prepare_chart_data(allocations_by_operator, params)
      end

      private

      def prepare_chart_data(allocations_by_operator, params)
        presence_data = []
        presence_pie_data = {}
        absence_pie_data = {}
        presence_rate_data = []

        daily_allocations = OperatorAllocation.filtered_params(params).where(from: params[:since].beginning_of_day..params[:till].end_of_day, absent: false).group_by_day(:from, format: '%Y-%m-%d').group(:operator_id).sum(:duration)

        allocations_by_operator.each do |operator_id, operator_allocations|
          operator = operator_allocations.first.operator
          durations = calculate_durations(operator_allocations)

          presence_data << {
            name: operator.full_name,
            data: { I18n.t('operator_allocations_controller.presence') => durations[:present], I18n.t('operator_allocations_controller.absence') => durations[:absent] }
          }

          presence_pie_data[operator.full_name] = durations[:present]
          absence_pie_data[operator.full_name] = durations[:absent]

          presence_rate_data << {
            name: operator.full_name || "Opérateur ##{operator_id}",
            data: { I18n.t('operator_allocations_controller.taux_de_presence') => durations[:rate] }
          }
        end

        daily_presence_chart_data = Operator.all.map do |operator|
          {
            name: operator.full_name,
            data: daily_allocations.select { |(_, id), _| id == operator.id }.transform_keys { |(date, _)| date }
          }
        end

        [presence_data, presence_pie_data, absence_pie_data, presence_rate_data, daily_presence_chart_data]
      end

      def calculate_durations(operator_allocations)
        present = operator_allocations.sum { |alloc| alloc.absent ? 0 : alloc.duration.to_f }
        total = operator_allocations.sum(&:duration).to_f
        absent = total - present
        rate = total.zero? ? 0 : (present / total * 100).round(2)

        { present: present, absent: absent, rate: rate }
      end

      def operator_status_by_day
        allocations_for_day = OperatorAllocation
                              .where(absent: false)
                              .filtered_params(params)

        allocations_present_actif = allocations_for_day
                                    .joins('INNER JOIN operator_allocations_machines oam ON oam.operator_allocation_id = operator_allocations.id')
                                    .distinct

        allocation_presents = allocations_for_day
                              .where.not(id: allocations_present_actif.select(:id))

        results = Hash.new { |h, k| h[k] = { allocation_present_actif: 0, allocation_presents: 0 } }

        allocations_present_actif.find_each do |alloc|
          (alloc.from.to_date..alloc.to.to_date).each do |day|
            results[day][:allocation_present_actif] += 1
          end
        end

        allocation_presents.find_each do |alloc|
          (alloc.from.to_date..alloc.to.to_date).each do |day|
            results[day][:allocation_presents] += 1
          end
        end

        results
      end
    end
  end
end
