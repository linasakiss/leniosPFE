ResetQualityCheckJob = Struct.new(:batch_id) do
  def perform
    batch = Batch.find_by(id: batch_id)
    return unless batch

    return unless batch.next_quality_check_date.present? && !batch.quality_check_validated.nil?

    batch.update!(quality_check_validated: nil, updated_at: Time.current)
  end
end
