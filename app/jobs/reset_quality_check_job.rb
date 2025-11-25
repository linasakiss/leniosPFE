ResetQualityCheckJob = Struct.new(:transaction_id) do
  def perform
    transaction = Transaction.find_by(id: transaction_id)
    return unless transaction

    return unless transaction.next_quality_check_date.present? && !transaction.quality_check_validated.nil?

    transaction.update!(quality_check_validated: nil, updated_at: Time.current)
  end
end
