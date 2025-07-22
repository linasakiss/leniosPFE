class QualityXlsx
  include SpreadsheetArchitect

  def initialize(defects:, totals:, since_date:, till_date:, operation_quality_controls:, quality_operations:)
    @defects = defects
    @totals = totals
    @since_date = since_date
    @till_date = till_date
    @operation_quality_controls = operation_quality_controls
    @quality_operations = quality_operations
  end

  def generate
    SpreadsheetArchitect.to_xlsx(
      headers: [],
      data: full_data
    )
  end

  private

  def full_data
    rows = []
    # Summary
    rows << ['Quality Report']
    rows << summary_headers
    rows << summary_row
    rows << ['']
    # Defects Table
    rows << defect_table_headers
    @defects.each do |defect|
      rows << [
        defect.name,
        defect.total_checks,
        defect.conform_quantity,
        defect.non_conform_quantity,
        defect.non_conformity_rate
      ]
    end
    rows << ['']
    # Details per defect
    @defects.each do |defect|
      rows << ["Details for: #{defect.name}"]
      rows << detail_headers
      quality_defect = QualityDefect.includes(quality_checks: %i[production product machine user]).find(defect.id)
      quality_defect.quality_checks.each do |qc|
        prod = qc.production
        product = qc.product
        machine = qc.machine
        user = qc.user
        operation_id = prod && (@quality_operations[prod.bom_id] || @quality_operations[prod.operation_id])
        op_qc = @operation_quality_controls[[operation_id, qc.quality_defect_id]]
        value_str =
          if qc.conform.nil?
            if op_qc && qc.value
              qc.value
            else
              qc.value.to_s || 'N/A'
            end
          else
            qc.conform ? 'Conform' : 'Non-Conform'
          end
        rows << [
          prod&.batch_number || 'N/A',
          product&.name || 'N/A',
          machine&.name || 'N/A',
          qc.dateTime.strftime('%Y-%m-%d %H:%M:%S'),
          user&.full_name || 'N/A',
          qc.control_type == '0' ? 'Auto control' : 'Quality agent',
          qc.note.presence || 'N/A',
          value_str
        ]
      end
      rows << ['']
    end
    rows
  end

  def summary_headers
    ['Total Checks', 'Conformities', 'Non-Conformities', 'Non-Conformity Rate']
  end

  def summary_row
    [@totals[:total_checks], @totals[:conform], @totals[:non_conform], "#{@totals[:rate]} %"]
  end

  def defect_table_headers
    ['Control Criteria', 'Control Performed', 'Conformities', 'No Conformities', 'Non-Conformity Rate']
  end

  def detail_headers
    ['Prod. No.', 'Product', 'Machine', 'Date/Time', 'Operator', 'Control Type', 'Notice', 'Value']
  end
end
