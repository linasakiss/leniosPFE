module Bi
  module Manufacturing
    class QualityController < BiController
      before_action :set_quality_defects, only: [:index]

      def index
        @total_qtity = QualityCheck.count
      end

      def quality_defects
        @quality_checkss = QualityDefect.find(params[:id]).quality_checks
      end

      private

      def set_quality_defects
        @quality_defects = QualityDefect.includes(:quality_checks).map do |defect|
          total_checks = defect.quality_checks.count
          conform_checks = defect.quality_checks.where(conform: true).count
          non_conform_checks = defect.quality_checks.where(conform: false).count

          # Handle checks where note is nil
          defect.quality_checks.where(note: nil).each do |qc|
            operation_quality_controls = OperationQualityControl.where(operation_id: qc.operation_id, quality_defect_id: qc.quality_defect_id)
            operation_quality_controls.each do |oqc|
              if qc.value > oqc.v_min && qc.value < oqc.v_max
                conform_checks += 1
              else
                non_conform_checks += 1
              end
            end
            @quality_check_conform_count = QualityCheck.where(conform: true).count + conform_checks
            @totalqtitynonconf = QualityCheck.where(conform: false).count + non_conform_checks
            @rate = (@totalqtitynonconf.to_f * 100 / QualityCheck.count.to_f).round(2)
          end

          non_conformity_rate = total_checks.positive? ? (non_conform_checks.to_f * 100 / total_checks.to_f).round(2) : 0

          defect.define_singleton_method(:total_checks) { total_checks }
          defect.define_singleton_method(:conform_quantity) { conform_checks }
          defect.define_singleton_method(:non_conform_quantity) { non_conform_checks }
          defect.define_singleton_method(:non_conformity_rate) { non_conformity_rate }

          defect
        end
      end
    end
  end
end
