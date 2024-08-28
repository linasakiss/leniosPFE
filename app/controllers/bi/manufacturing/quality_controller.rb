module Bi
  module Manufacturing
    class QualityController < BiController
      def index
        @filtred_quality_defects = QualityDefect.filtered_with_quality_checks(params)

        @total_conform_checks = 0
        @total_non_conform_checks = 0
        @total_quality_check = 0

        @quality_defects = @filtred_quality_defects.map do |defect|
          total_checks = defect.quality_checks.count
          conform_checks = defect.quality_checks.where(conform: true).count
          non_conform_checks = defect.quality_checks.where(conform: false).count

          defect.quality_checks.where.not(value: nil).each do |qc|
            operation_quality_controls = OperationQualityControl.where(operation_id: qc.operation_id, quality_defect_id: qc.quality_defect_id)

            operation_quality_controls.each do |oqc|
              if qc.value >= oqc.v_min && qc.value <= oqc.v_max
                conform_checks += 1
              else
                non_conform_checks += 1
              end
            end
          end

          non_conformity_rate = (non_conform_checks.to_f * 100 / total_checks.to_f).round(2)

          @total_conform_checks += conform_checks
          @total_non_conform_checks += non_conform_checks
          @total_quality_check += total_checks
          @total_non_conformity_rate = (@total_non_conform_checks.to_f * 100 / @total_quality_check.to_f).round(2)

          defect.define_singleton_method(:total_checks) { total_checks }
          defect.define_singleton_method(:conform_quantity) { conform_checks }
          defect.define_singleton_method(:non_conform_quantity) { non_conform_checks }
          defect.define_singleton_method(:non_conformity_rate) { non_conformity_rate }

          defect
        end
      end

      def quality_defects
        @quality_checks = QualityDefect.find(params[:id]).quality_checks.where(checkable_type: 'Workorder')
      end
    end
  end
end
