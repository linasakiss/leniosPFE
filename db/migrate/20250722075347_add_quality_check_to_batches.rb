class AddQualityCheckToBatches < ActiveRecord::Migration[6.1]
  def change
    add_column :batches, :next_quality_check_date, :datetime
    add_column :batches, :quality_check_validated, :boolean, default: nil
  end
end
