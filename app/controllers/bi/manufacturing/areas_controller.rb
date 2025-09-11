module Bi
  module Manufacturing
    class AreasController < BiController
      def index
        load_areas_and_selected_area
        load_machines
        initialize_metrics
        load_products
        load_product_categories

        compute_machine_metrics

        @downtime_data = downtime_duration_by_machine_and_category(@machines)
        @category_downtime_chart_data = flatten_to_category_duration(@downtime_data)
        @pareto_data = downtime_percentages_by_category(@machines)
        @downtime_chart_data = downtime_column_chart_data_with_percentage(@machines)
        # New card metrics
        @total_machines = Machine.undeleted_machine.count
        @total_machines_in_area = @machines.count
        machines_in_downtime_ids = @machines.joins(:downtimes).where("? BETWEEN downtimes.end_datetime - (downtimes.duration * INTERVAL '1 hour') AND downtimes.end_datetime", Time.current).pluck(:id).uniq
        @total_machines_in_downtime = machines_in_downtime_ids.size
        machines_in_production_ids = @machines.joins(:workorders).where(workorders: { status: Workorder.statuses[:production] }).pluck(:id).uniq
        # Refined active machines are those currently in production but NOT in downtime
        refined_active_machine_ids = machines_in_production_ids - machines_in_downtime_ids
        @total_active_machines = refined_active_machine_ids.count
        # Unavailable machines include all machines that are either in downtime or already active in production
        unavailable_machine_ids = (refined_active_machine_ids + machines_in_downtime_ids).uniq
        # Total available machines are those in the area that are not in the unavailable list
        @total_available_machines = @total_machines_in_area - @machines.where(id: unavailable_machine_ids).count
        base_productions = Production.where(machine_id: @machines.map(&:id)).filtred_params(@filter_params)
        base_productions = base_productions.where(product_id: params[:product_id]) if params[:product_id].present?
        base_productions = base_productions.joins(:product).where(products: { product_category_id: params[:product_category_id] }) if params[:product_category_id].present?

        months = base_productions
                 .select("DATE_TRUNC('month', productions.date) AS month")
                 .group("DATE_TRUNC('month', productions.date)")
                 .order('month ASC')
                 .map(&:month)

        @machine_trs_trg_data = months.map do |month_start|
          month_end = month_start.next_month

          trs_values = []
          trg_values = []

          @machines.each do |machine|
            month_productions = base_productions.where(machine_id: machine.id, date: month_start...month_end)
            next if month_productions.empty?

            month_downtimes = Downtime.where(machine_id: machine.id)
                                      .filtred_params(@filter_params)
                                      .where(created_at: month_start...month_end)

            metrics = calculate_oee_ooe_for(machine, month_downtimes, month_productions)
            trs_values << [metrics[:oee], 100].min
            trg_values << [metrics[:ooe], 100].min
          end

          next if trs_values.empty? || trg_values.empty?

          {
            month: month_start.strftime('%b %Y'),
            TRS: (trs_values.sum / trs_values.size).round(2),
            TRG: (trg_values.sum / trg_values.size).round(2),
            TRS_target: (@machines.map(&:oee).compact.sum.to_f / @machines.size),
            TRG_target: (@machines.map(&:ooe).compact.sum.to_f / @machines.size)
          }
        end.compact
      end

      def area_machine
        @area = Area.find(params[:id])

        respond_to do |format|
          format.turbo_stream { render partial: 'bi/manufacturing/area/area_machine', locals: { area: @area } }
          format.html
        end
      end

      private

      def load_areas_and_selected_area
        @areas = Area.order(:name)
        @area = Area.find_by(id: params[:area_id]) || @areas.first
      end

      def load_machines
        @machines = @area.present? ? Machine.undeleted_machine.where(area: @area).order(:name) : []
      end

      def initialize_metrics
        @machine_oee_ooe_data = []
        @machine_qualities = {}
        @machine_performances = {}
        @machine_availabilities = {}
        @machine_non_conform_qualities_rate = {}
        @machine_occupency = {}
        @machine_quantities = {}
        @machine_quantities_non_conform = {}
      end

      def load_products
        @products = Product.joins(:productions).distinct.order(:name)
      end

      def load_product_categories
        @product_categories = ProductCategory.joins(products: :productions)
                                             .distinct
                                             .order(:name)
      end

      def calculate_oee_ooe_for(machine, downtimes, productions)
        oee = Oee::Calculation.new(@current_company, machine, area_params, downtimes: downtimes, productions: productions)
        ooe = Ooe::Calculation.new(@current_company, machine, area_params, downtimes: downtimes, productions: productions)
        { oee: oee.oee.to_f, ooe: ooe.ooe.to_f }
      end

      def compute_machine_metrics
        machine_ids = @machines.map(&:id)
        downtimes = Downtime.includes(:downtime_issue).where(micro: false, machine_id: machine_ids).filtred_params(@filter_params)
        productions = Production.where(machine_id: machine_ids).filtred_params(@filter_params)
        productions = productions.where(product_id: params[:product_id]) if params[:product_id].present?
        productions = productions.joins(:product).where(products: { product_category_id: params[:product_category_id] }) if params[:product_category_id].present?

        downtimes_by_machine = downtimes.group_by(&:machine_id)
        productions_by_machine = productions.group_by(&:machine_id)

        @machines.each do |machine|
          compute_metrics_for_machine(machine, downtimes_by_machine[machine.id] || [], productions_by_machine[machine.id] || [])
        end

        @machine_oee_ooe_data = @machine_oee_ooe_data.sort_by { |data| data[:OOE] }
      end

      def compute_metrics_for_machine(machine, downtimes, productions)
        results = calculate_oee_ooe_for(machine, downtimes, productions)

        @machine_oee_ooe_data << {
          name: machine.name,
          OEE: [results[:oee], 100].min,
          OOE: [results[:ooe], 100].min,
          OEE_target: machine.oee.to_f,
          OOE_target: machine.ooe.to_f
        }

        oee = Oee::Calculation.new(@current_company, machine, area_params, downtimes: downtimes, productions: productions)
        @machine_qualities[machine.name] = oee.quality.round(2)
        @machine_performances[machine.name] = oee.performance
        @machine_availabilities[machine.name] = oee.availability
        @machine_non_conform_qualities_rate[machine.name] = {
          value: (100 - oee.quality.round(2)).round(2),
          target: machine.non_conformity_threshold.to_f
        }
        @machine_occupency[machine.name] = oee.occupency
        @machine_quantities[machine.name] = productions.sum(&:quantity).round(2)
        @machine_quantities_non_conform[machine.name] = productions.sum(&:defective_quantity).round(2)
      end

      def downtime_duration_by_machine_and_category(machines)
        downtimes = fetch_downtimes(machines)
        group_downtimes_by_machine(downtimes)
      end

      def fetch_downtimes(machines)
        Downtime
          .includes(:machine, :downtime_issue, :downtime_category)
          .where(machine_id: machines.map(&:id))
          .normal_downtime
      end

      def group_downtimes_by_machine(downtimes)
        result = {}
        downtimes.group_by(&:machine).each do |machine, dts|
          result[machine.name] ||= {}
          group_downtimes_by_category(machine, dts, result)
        end
        result
      end

      def group_downtimes_by_category(machine, downtimes, result)
        downtimes.group_by(&:downtime_category).each do |category, dts_by_cat|
          result[machine.name][category&.name || 'Uncategorized'] ||= {}
          group_downtimes_by_issue(category, dts_by_cat, result[machine.name])
        end
      end

      def group_downtimes_by_issue(category, downtimes, machine_result)
        downtimes.group_by(&:downtime_issue).each do |issue, dts_by_issue|
          issue_name = issue&.name || issue&.slug || 'Unknown issue'
          machine_result[category&.name || 'Uncategorized'][issue_name] = dts_by_issue.sum(&:duration).round(2)
        end
      end

      def flatten_to_category_duration(data)
        data.transform_values do |category_data|
          category_data.transform_values(&:values).transform_values { |arr| arr.sum.round(2) }
        end
      end

      def area_params
        params.permit(:since, :till, :area_id, :machine_id, :start_date, :end_date).to_h
      end

      def downtime_percentages_by_category(machines)
        filtered_downtimes = Downtime.filtred_params(@filter_params)
                                     .where(machine_id: machines.map(&:id))
                                     .includes(:downtime_issue, :downtime_category)

        categories = []

        filtered_downtimes.group_by(&:downtime_category).each do |category, downtimes_by_cat|
          category_name = category&.name || 'Uncategorized'
          total_duration = downtimes_by_cat.sum(&:duration).round(2)

          issues = downtimes_by_cat.group_by(&:downtime_issue).map do |issue, dts_by_issue|
            issue_name = issue&.safe_name || 'Unknown'
            issue_duration = dts_by_issue.sum(&:duration).round(2)
            percent = total_duration.positive? ? ((issue_duration / total_duration) * 100).round(2) : 0

            {
              issue: issue_name,
              downtime_percentage: percent
            }
          end

          categories << {
            category: category_name,
            total_duration: total_duration,
            issues: issues
          }
        end

        total_duration_all = categories.sum { |c| c[:total_duration] }
        cumulative = 0
        categories.each do |c|
          cumulative += c[:total_duration]
          c[:cumulative_percentage] = total_duration_all.positive? ? (cumulative / total_duration_all * 100).round(2) : 0
        end

        categories
      end

      def downtime_column_chart_data_with_percentage(machines)
        downtimes = Downtime.filtred_params(@filter_params)
                            .where(machine_id: machines.map(&:id))
                            .includes(:downtime_issue, :downtime_category)

        categories = downtimes.group_by { |dt| dt.downtime_category&.name || 'Uncategorized' }

        total_all_downtimes = downtimes.sum(&:duration).round(2)

        bars = {}
        percentages = {}

        categories.each do |category_name, dts|
          total_category = dts.sum(&:duration).round(2)
          percent_of_total = total_all_downtimes.positive? ? ((total_category / total_all_downtimes) * 100).round(2) : 0

          bars[category_name] = total_category
          percentages[category_name] = percent_of_total
        end

        bars['Total'] = total_all_downtimes
        percentages['Total'] = 100

        {
          bars: bars,
          percentages: percentages
        }
      end
    end
  end
end
