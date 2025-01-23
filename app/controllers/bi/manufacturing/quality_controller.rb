module Bi
  module Manufacturing
    class QualityController < BiController
      def index
        checkable_type = 'Workorder'

        @filtred_quality_checks = QualityCheck.where(checkable_type: checkable_type).filtred_params(params)

        @total_conform_checks = 0
        @total_non_conform_checks = 0
        @total_quality_check = 0

        @quality_defects = @filtred_quality_checks.includes(:quality_defect).map(&:quality_defect).uniq

        @quality_defects.each do |defect|
          quality_data = defect.calculate_quality_checks_with_filtered_checks(@filtred_quality_checks, checkable_type)

          @total_conform_checks += quality_data[:conform_checks]
          @total_non_conform_checks += quality_data[:non_conform_checks]
          @total_quality_check += quality_data[:total_checks]

          @total_non_conformity_rate = @total_quality_check.positive? ? (@total_non_conform_checks.to_f * 100 / @total_quality_check.to_f).round(2) : 0

          defect.define_singleton_method(:total_checks) { quality_data[:total_checks] }
          defect.define_singleton_method(:conform_quantity) { quality_data[:conform_checks] }
          defect.define_singleton_method(:non_conform_quantity) { quality_data[:non_conform_checks] }
          defect.define_singleton_method(:non_conformity_rate) { quality_data[:non_conformity_rate] }
        end

        return if params[:quality_defect_selected].blank?

        @selected_defect = QualityDefect.find(params[:quality_defect_selected])
        quality_data = @selected_defect.calculate_quality_checks_with_filtered_checks(@filtred_quality_checks, checkable_type)

        @chart_data = [
          { name: 'Conforme', data: { @selected_defect.name => 100 - quality_data[:non_conformity_rate] } },
          { name: 'Non Conforme', data: { @selected_defect.name => quality_data[:non_conformity_rate] } }
        ]

        return unless @selected_defect.quality_defect_type == 'value'

        operation_quality_controls = OperationQualityControl.where(quality_defect_id: @selected_defect.id)
        v_min = operation_quality_controls.minimum(:v_min)
        v_max = operation_quality_controls.maximum(:v_max)

        @chart_data_2 = @filtred_quality_checks.where(quality_defect_id: @selected_defect.id).where.not(value: nil).map do |check|
          {
            date: check.dateTime.strftime('%Y-%m-%d %H:%M:%S'),
            value: check.value.to_f,
            v_min: v_min,
            v_max: v_max
          }
        end
      end

      def quality_defects
        @quality_checks = QualityCheck.where(quality_defect_id: params[:id], checkable_type: 'Workorder').merge(QualityCheck.filtred_params(params)).order(created_at: :desc)
      end
    end
  end
end
