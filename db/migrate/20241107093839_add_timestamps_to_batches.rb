class AddTimestampsToBatches < ActiveRecord::Migration[6.1]
  def change
    add_timestamps :batches, default: nil, null: true
  end
end
