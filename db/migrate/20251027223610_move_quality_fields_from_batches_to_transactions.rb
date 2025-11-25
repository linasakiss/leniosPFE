class MoveQualityFieldsFromBatchesToTransactions < ActiveRecord::Migration[6.1]
  def change
    add_column :transactions, :next_quality_check_date, :datetime
    add_column :transactions, :quality_check_validated, :boolean, default: nil
  end
end
