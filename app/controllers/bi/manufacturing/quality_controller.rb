module Bi
  module Manufacturing
    class QualityController < BiController
      def index
        checkable_type = 'Workorder'

        @filtred_quality_defects = QualityDefect.filtered_with_quality_checks(params)

        @total_conform_checks = 0
        @total_non_conform_checks = 0
        @total_quality_check = 0

        @quality_defects = @filtred_quality_defects.map do |defect|
          quality_data = defect.calculate_quality_checks(checkable_type)

          @total_conform_checks += quality_data[:conform_checks]
          @total_non_conform_checks += quality_data[:non_conform_checks]
          @total_quality_check += quality_data[:total_checks]

          @total_non_conformity_rate = @total_quality_check.positive? ? (@total_non_conform_checks.to_f * 100 / @total_quality_check.to_f).round(2) : 0

          defect.define_singleton_method(:total_checks) { quality_data[:total_checks] }
          defect.define_singleton_method(:conform_quantity) { quality_data[:conform_checks] }
          defect.define_singleton_method(:non_conform_quantity) { quality_data[:non_conform_checks] }
          defect.define_singleton_method(:non_conformity_rate) { quality_data[:non_conformity_rate] }

          defect
        end
      end

      def quality_defects
        @quality_checks = QualityDefect.find(params[:id]).quality_checks.where(checkable_type: 'Workorder')
      end
    end
  end
end
