module Bi
  module Manufacturing
    class AreasController < BiController
      def index
        params
        load_areas_and_selected_area
        load_machines
        initialize_metrics
        load_products
        load_product_categories
        load_scrap_data
        compute_machine_metrics
        compute_machine_metrics_by_shift
        @productions_summary = production_delay(@machines, params)
        @downtime_data = downtime_duration_by_machine_and_category(@machines)
        @category_downtime_chart_data = flatten_to_category_duration(@downtime_data)
        @result = downtime_percentages_by_category(@machines)
        @issues_by_machine = @result[:issues_by_machine]
        @pareto_data = @result[:categories]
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
        @daily_results = build_daily_results(@machines, params)
        default_since = Time.zone.today.beginning_of_month
        default_till  = Time.zone.today.end_of_day

        since = params[:since].is_a?(Time) ? params[:since] : (Time.zone.parse(params[:since]) rescue default_since)
        till  = params[:till].is_a?(Time)  ? params[:till]  : (Time.zone.parse(params[:till])  rescue default_till)

        is_default_filter = (since.to_date == default_since.to_date && till.to_date == default_till.to_date)

        base_productions = Production.where(machine_id: @machines.map(&:id))
        base_productions = base_productions.where(product_id: params[:product_id]) if params[:product_id].present?
        base_productions = base_productions.joins(:product).where(products: { product_category_id: params[:product_category_id] }) if params[:product_category_id].present?
        unless is_default_filter
          base_productions = base_productions.filtred_params(params)

        end
        if is_default_filter
          year_start = Time.zone.local(since.year, 1, 1)
          current_month = Time.zone.now.beginning_of_month

          months = []
          month = year_start.beginning_of_month
          while month <= current_month
            months << month
            month = month.next_month
          end
        else
          months = []
          month = since.beginning_of_month
          while month <= till.beginning_of_month
            months << month
            month = month.next_month
          end
        end

        @machine_trs_trg_data = months.map do |month_start|
          month_end = month_start.next_month

          trs_values = []
          trg_values = []

          @machines.each do |machine|
            month_productions = base_productions.where(machine_id: machine.id, date: month_start...month_end)
            next if month_productions.empty?

            month_downtimes = Downtime.where(machine_id: machine.id)
                                      .where(created_at: month_start...month_end)

            metrics = calculate_oee_ooe_for(machine, month_downtimes, month_productions)
            trs_values << [metrics[:oee], 100].min
            trg_values << [metrics[:ooe], 100].min
          end

          {
            month: month_start.strftime('%b %Y'),
            TRS: trs_values.empty? ? 0 : (trs_values.sum / trs_values.size).round(2),
            TRG: trg_values.empty? ? 0 : (trg_values.sum / trg_values.size).round(2),
            TRS_target: (@machines.map(&:oee).compact.sum.to_f / @machines.size),
            TRG_target: (@machines.map(&:ooe).compact.sum.to_f / @machines.size)
          }
        end
      end

      def production_delay(machines, params)
        duration_shifts = calculate_default_duration_shifts
        since = params[:since].present? ? params[:since].to_date : nil
        till = params[:till].present? ? params[:till].to_date : nil
        results = []

        productions = Production.where(machine_id: machines.map(&:id))
                                .filtred_params(params)
                                .includes(:machine, :bom, bom: :operations)
                                .group_by(&:workorder_id)

        productions.each do |wo_id, prods|
          wo = Workorder.find_by(id: wo_id)
          next unless wo

          quantity_planned = wo.quantity.to_f
          bom = Bom.find_by(id: prods.first&.bom_id) || wo.bom
          bom_operations = bom&.operations&.where&.not(operation_type: 'quality_control')
          if bom_operations&.size.to_i > 1
            process_multi_operation_workorder(wo, prods, bom_operations, quantity_planned,
                                              duration_shifts, since, till, results)
          else
            process_single_operation_workorder(wo, prods, quantity_planned,
                                               duration_shifts, since, till, results)
          end
        end

        final_results = results.group_by { |r| [r[:workorder], r[:operation_id]] }
                               .values
                               .map { |rows| rows.max_by { |r| r[:date] } }

        final_results.reject { |r| r[:retard].to_f.abs <= 0.001 }
      end

      def area_machine
        @area = Area.find(params[:id])
        load_machines
        initialize_metrics
        compute_machine_metrics

        respond_to do |format|
          format.turbo_stream { render partial: 'bi/manufacturing/areas/area_machine', locals: { area: @area, average_quality: @average_quality, average_performance: @average_performance, average_availability: @average_availability } }
          format.html
        end
      end

      private

      def load_areas_and_selected_area
        @areas = Area.order(:name)
        @area = Area.find_by(id: params[:area_id]) || @areas.first
      end

      def load_machines
        @machines = @area.present? ? Machine.undeleted_machine.where(area: @area).order(:name) : Machine.none
      end

      def initialize_metrics
        @machine_oee_ooe_data = []
        @machine_qualities = {}
        @machine_performances = {}
        @machine_availabilities = {}
        @machine_non_conform_qualities_rate = {}
        @machine_occupency = {}
        @average_quality = 0
        @average_performance = 0
        @average_availability = 0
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
        downtimes = Downtime.includes(:downtime_issue).where(micro: false, machine_id: machine_ids).filtred_params(params)
        productions = Production.where(machine_id: machine_ids).filtred_params(params)
        productions = productions.where(product_id: params[:product_id]) if params[:product_id].present?
        productions = productions.joins(:product).where(products: { product_category_id: params[:product_category_id] }) if params[:product_category_id].present?

        downtimes_by_machine = downtimes.group_by(&:machine_id)
        productions_by_machine = productions.group_by(&:machine_id)

        total_quality = 0
        total_performance = 0
        total_availability = 0

        @machines.each do |machine|
          compute_metrics_for_machine(machine, downtimes_by_machine[machine.id] || [], productions_by_machine[machine.id] || [])
          total_quality += @machine_qualities[machine.name]
          total_performance += @machine_performances[machine.name]
          total_availability += @machine_availabilities[machine.name]
        end

        if @machines.any?
          @average_quality = (total_quality / @machines.count).round(2)
          @average_performance = (total_performance / @machines.count).round(2)
          @average_availability = (total_availability / @machines.count).round(2)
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
          value: (productions.sum { |p| p.defective_quantity.to_f } * 100.0 / (productions.sum { |p| p.quantity.to_f } + productions.sum { |p| p.defective_quantity.to_f })).round(2),
          target: machine.non_conformity_threshold.to_f
        }

        @machine_occupency[machine.name] = oee.occupency
        @machine_quantities[machine.name] = productions.sum { |p| p.quantity.to_f }.round(2)
        @machine_quantities_non_conform[machine.name] = productions.sum { |p| p.defective_quantity.to_f }.round(2)
      end

      def downtime_duration_by_machine_and_category(machines)
        downtimes = fetch_downtimes(machines)
        group_downtimes_by_machine(downtimes)
      end

      def fetch_downtimes(machines)
        Downtime
          .includes(:machine, :downtime_issue, :downtime_category)
          .where(machine_id: machines.map(&:id)).filtred_params(params)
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

      def dominant_category_percentages(data, threshold = 80)
        result = {}

        data.each do |machine, categories|
          total = categories.values.sum.to_f
          next if total.zero?

          categories.each do |category, duration|
            percent = (duration / total * 100).round(2)
            if percent >= threshold
              result[machine] ||= {}
              result[machine][category] = percent
            end
          end
        end

        result
      end

      def area_params
        params.permit(:since, :till, :area_id, :machine_id, :start_date, :end_date).to_h
      end

      def downtime_percentages_by_category(machines)
        filtered_downtimes = Downtime.filtred_params(params)
                                     .where(machine_id: machines.map(&:id))
                                     .includes(:downtime_issue, :downtime_category, :machine)

        categories = []
        issues_by_machine = []
        total_duration_all = 0.0

        filtered_downtimes.group_by(&:downtime_category).each do |category, downtimes_by_cat|
          category_name = category&.name || 'Uncategorized'
          total_duration = downtimes_by_cat.sum(&:duration).round(2)
          total_duration_all += total_duration

          # issues
          issues = downtimes_by_cat.group_by(&:downtime_issue).map do |issue, dts_by_issue|
            issue_name = issue&.safe_name || 'Unknown'
            issue_duration = dts_by_issue.sum(&:duration).round(2)
            percent = total_duration.positive? ? ((issue_duration / total_duration) * 100).round(2) : 0

            {
              issue: issue_name,
              downtime_percentage: percent,
              downtime_entries: dts_by_issue,
              total_duration: issue_duration
            }
          end

          # issues (~80%)
          dominant_percent = 0.0
          issues.sort_by { |i| -i[:downtime_percentage] }.each do |issue|
            break if dominant_percent >= 80.0

            machines_data = issue[:downtime_entries].group_by(&:machine).map do |machine, dts_by_machine|
              machine_name = machine&.name || 'Unknown Machine'
              machine_duration = dts_by_machine.sum(&:duration).round(2)
              machine_percent = ((machine_duration / issue[:total_duration]) * 100).round(2)

              { machine: machine_name, percent: machine_percent }
            end

            issues_by_machine << {
              issue: issue[:issue],
              category: category_name,
              total_duration: issue[:total_duration],
              machines: machines_data
            }

            dominant_percent += issue[:downtime_percentage]
          end

          categories << {
            category: category_name,
            total_duration: total_duration,
            issues: issues
          }
        end

        # cumulative
        cumulative = 0.0
        categories.each do |c|
          cumulative += c[:total_duration]
          c[:cumulative_percentage] = total_duration_all.positive? ? (cumulative / total_duration_all * 100).round(2) : 0
        end

        { categories: categories, issues_by_machine: issues_by_machine }
      end

      def downtime_column_chart_data_with_percentage(machines)
        downtimes = Downtime.filtred_params(params)
                            .where(machine_id: machines.map(&:id))
                            .includes(:downtime_issue, :downtime_category)

        categories = downtimes.group_by { |dt| dt.downtime_category&.name || 'Uncategorized' }

        total_all_downtimes = downtimes.sum(&:duration).round(2)

        bars = {}
        percentages = {}

        categories.each do |category_name, dts|
          total_category = (dts || []).sum(&:duration).to_f.round(2)
          percent_of_total = total_all_downtimes.positive? ? ((total_category / total_all_downtimes) * 100).round(2) : 0

          bars[category_name] = total_category
          percentages[category_name] = percent_of_total
        end

        bars['Total'] = total_all_downtimes
        percentages['Total'] = total_all_downtimes.positive? ? 100 : 0

        {
          bars: bars,
          percentages: percentages
        }
      end

      def load_scrap_data
        scrap_wastes = Production.where(machine_id: @machines.map(&:id)).filtred_params(params)

        scrap_quantities_by_product = scrap_wastes.group(:product_id).sum(:defective_quantity)

        raw_data = Product.where(id: scrap_quantities_by_product.keys).map do |product|
          { name: product.name, quantity: scrap_quantities_by_product[product.id] || 0 }
        end
        raw_data = raw_data.reject { |h| h[:quantity].zero? }
        sorted_data = raw_data.sort_by { |h| -h[:quantity] }

        total = sorted_data.sum { |h| h[:quantity] }
        running_total = 0.0
        @scrap_data_by_product = sorted_data.map do |item|
          running_total += item[:quantity]
          item.merge(cumulative_percentage: total.positive? ? ((running_total / total) * 100).round(2) : 0)
        end
      end

      def build_daily_results(machines, params)
        machine_ids = machines.map(&:id)

        downtimes = Downtime.includes(:downtime_issue)
                            .where(micro: false, machine_id: machine_ids)
                            .filtred_params(params)

        productions = Production.where(machine_id: machine_ids)
                                .filtred_params(params)

        downtimes_by_machine_day   = downtimes.group_by { |d| [d.machine_id, d.end_datetime.to_date] }
        productions_by_machine_day = productions.group_by { |p| [p.machine_id, p.date.to_date] }
        start_date = params[:since]&.to_date
        end_date   = params[:till]&.to_date
        all_days   = (start_date..end_date).to_a if start_date && end_date
        # key = day, value = array of results for each machine
        daily_machine_results = Hash.new { |h, k| h[k] = [] }
        # Iterate over all unique [machine_id, day] pairs found in downtimes or productions
        (downtimes_by_machine_day.keys + productions_by_machine_day.keys).uniq.each do |machine_id, day|
          machine = machines.find { |m| m.id == machine_id }
          day_downtimes   = downtimes_by_machine_day[[machine_id, day]] || []
          day_productions = productions_by_machine_day[[machine_id, day]] || []

          oee = Oee::Calculation.new(
            @current_company,
            machine,
            params,
            downtimes: day_downtimes,
            productions: day_productions
          )

          daily_machine_results[day] << {
            performance: oee.performance,
            quality: oee.quality,
            availability: oee.availability,
            oee: [oee.oee, 100].min
          }
        end

        default_day_results = machines.map do
          { performance: 0, quality: 0, availability: 100, oee: 0 }
        end
        full_results = (all_days || daily_machine_results.keys).index_with do |day|
          if daily_machine_results.key?(day)
            daily_machine_results[day]
          else
            default_day_results
          end
        end

        @daily_results = full_results.transform_values do |values|
          {
            performance: values.sum { |v| v[:performance] } / values.size.to_f,
            quality: values.sum { |v| v[:quality] } / values.size.to_f,
            availability: values.sum { |v| v[:availability] } / values.size.to_f,
            oee: values.sum { |v| v[:oee] } / values.size.to_f
          }
        end
      end

      def compute_machine_metrics_by_shift
        machine_ids = @machines.map(&:id)
        all_downtimes = Downtime.includes(:downtime_issue)
                                .where(machine_id: machine_ids, micro: false)
                                .filtred_params(params)
        all_productions = Production.where(machine_id: machine_ids)
                                    .filtred_params(params)
        all_productions = all_productions.where(product_id: params[:product_id]) if params[:product_id].present?
        if params[:product_category_id].present?
          all_productions = all_productions.joins(:product)
                                           .where(products: { product_category_id: params[:product_category_id] })
        end

        shift_map = Shift.where(id: (all_downtimes.pluck(:shift_id) + all_productions.pluck(:shift_id)).uniq.compact)
                         .index_by(&:id)

        @machines_data = @machines.map do |machine|
          shift_ids = (
            all_downtimes.select { |d| d.machine_id == machine.id }.map(&:shift_id) +
            all_productions.select { |p| p.machine_id == machine.id }.map(&:shift_id)
          ).uniq.compact

          {
            machine: machine.name,
            oee_machine: machine.oee || 0,
            ooe_machine: machine.ooe || 0,
            shifts: shift_ids.map do |shift_id|
                      shift_name = shift_map[shift_id]&.name || "Shift #{shift_id}"
                      downtimes = all_downtimes.select { |d| d.machine_id == machine.id && d.shift_id == shift_id }
                      productions = all_productions.select { |p| p.machine_id == machine.id && p.shift_id == shift_id }

                      oee_calc = Oee::Calculation.new(@current_company, machine, area_params.merge(shift_id: shift_id),
                                                      downtimes: downtimes, productions: productions)
                      ooe_calc = Ooe::Calculation.new(@current_company, machine, area_params.merge(shift_id: shift_id),
                                                      downtimes: downtimes, productions: productions)

                      {
                        shift_id: shift_id,
                        shift_name: shift_name,
                        oee: [oee_calc.oee.to_f, 100].min,
                        ooe: [ooe_calc.ooe.to_f, 100].min
                      }
                    end
          }
        end

        shift_ids = @machines_data.flat_map { |m| m[:shifts].map { |s| s[:shift_id] } }.uniq.sort

        @oee_by_shift = shift_ids.map do |shift_id|
          shift_name = @machines_data.flat_map { |m| m[:shifts] }.find { |s| s[:shift_id] == shift_id }&.dig(:shift_name) || "#{t('.shift')} #{shift_id}"
          {
            shift: shift_name,
            data: @machines_data.map do |machine|
              shift = machine[:shifts].find { |s| s[:shift_id] == shift_id }
              [machine[:machine], shift ? shift[:oee] : 0]
            end.to_h
          }
        end

        @ooe_by_shift = shift_ids.map do |shift_id|
          shift_name = @machines_data.flat_map { |m| m[:shifts] }.find { |s| s[:shift_id] == shift_id }&.dig(:shift_name) || "#{t('.shift')} #{shift_id}"
          {
            shift: shift_name,
            data: @machines_data.map do |machine|
              shift = machine[:shifts].find { |s| s[:shift_id] == shift_id }
              [machine[:machine], shift ? shift[:ooe] : 0]
            end.to_h
          }
        end
      end

      def calculate_default_duration_shifts
        Shift.all
             .select { |s| s.from.to_date == s.to.to_date }
             .sum(&:duration)
      end

      def include_day?(day, since, till)
        return false if since && day < since
        return false if till && day > till

        true
      end

      def progress_percentage(produced, planned)
        return 0.0 if planned.to_f.zero?

        ((produced / planned) * 100).round(2)
      end

      def sum_quantity_for_day(prods, day)
        prods.select { |p| p.date.to_date == day }
             .sum { |p| p.quantity.to_f }
      end

      def build_machine_stats(prods, quantity_planned, duration_shifts)
        machines_data = prods.map do |p|
          op = OperationsMachine.find_by(operation_id: p.operation_id, machine_id: p.machine_id)
          {
            machine_name: p.machine&.name || 'Machine_Deleted',
            machine_capacity: op&.batch_size.to_f,
            machine_time: op&.batch_duration.to_f
          }
        end

        max_machine = machines_data.max_by { |m| m[:machine_capacity] }
        return nil unless max_machine

        active_duration_shifts = duration_shifts
        machine_time = max_machine[:machine_time]
        quantity_attendue = machine_time.nonzero? ? (max_machine[:machine_capacity] * active_duration_shifts) / machine_time : 0
        prod_nbr_day_attendue = quantity_attendue.nonzero? ? (quantity_planned / quantity_attendue) : 0
        start_date = prods.min_by(&:date)&.date&.to_date
        return nil unless start_date

        {
          machine_name: max_machine[:machine_name],
          quantity_attendue: quantity_attendue,
          start_date: start_date,
          date_end: prod_nbr_day_attendue > 1 ? (start_date + prod_nbr_day_attendue.ceil - 1) : start_date,
          current_date: Time.zone.today
        }
      end

      def process_multi_operation_workorder(work, prods, bom_operations, quantity_planned,
                                            duration_shifts, since, till, results)
        prods_by_operation = prods.group_by(&:operation_id)
        bom_operations.each do |operation|
          operation_prods = prods_by_operation[operation.id] || []
          next if operation_prods.empty?

          process_series(operation_prods, work, quantity_planned,
                         duration_shifts, since, till, results, operation)
        end
      end

      def process_single_operation_workorder(work, prods, quantity_planned,
                                             duration_shifts, since, till, results)
        process_series(prods, work, quantity_planned,
                       duration_shifts, since, till, results, nil)
      end

      def process_series(prods, work, quantity_planned,
                         duration_shifts, since, till, results, operation)
        stats = build_machine_stats(prods, quantity_planned, duration_shifts)
        return unless stats

        retard_cumule = 0.0
        produced_quantity = 0.0

        base_payload = {
          workorder: work.beautiful_name,
          machine: stats[:machine_name]
        }

        if operation
          base_payload[:operation_id] = operation.id
          base_payload[:operation_name] = operation.name
        end

        extra_payload = base_payload.dup
        produced_quantity_wo = work.produced_quantity.to_f
        day_index = 0
        (stats[:start_date]..stats[:date_end]).each do |day|
          break if work.status != 'production'

          day_index += 1
          sum_quantity_day = sum_quantity_for_day(prods, day)
          produced_quantity += sum_quantity_day
          expected_cumulative = stats[:quantity_attendue].to_f * day_index
          retard_day = if stats[:quantity_attendue].nonzero?
                         if produced_quantity >= work.quantity.to_f
                           (produced_quantity - work.quantity.to_f) / stats[:quantity_attendue].to_f
                         else
                           (produced_quantity - expected_cumulative) / stats[:quantity_attendue].to_f
                         end
                       else
                         0
                       end
          retard_cumule += retard_day
          next unless include_day?(day, since, till)

          results << base_payload.merge(
            date: day,
            retard: retard_cumule,
            quantity_planned: quantity_planned,
            workorder_progress: progress_percentage(produced_quantity_wo, quantity_planned),
            produced_quantity: produced_quantity
          )
        end
        return unless produced_quantity < quantity_planned && stats[:current_date] > stats[:date_end]

        ((stats[:date_end] + 1)..stats[:current_date]).each do |day|
          break if work.status != 'production'

          retard_cumule -= 1
          next unless include_day?(day, since, till)

          results << extra_payload.merge(
            date: day,
            retard: retard_cumule,
            quantity_planned: quantity_planned,
            workorder_progress: progress_percentage(produced_quantity_wo, quantity_planned),
            produced_quantity: produced_quantity
          )
        end
      end
    end
  end
end
