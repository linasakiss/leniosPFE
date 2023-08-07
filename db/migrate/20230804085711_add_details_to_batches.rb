class AddDetailsToBatches < ActiveRecord::Migration[6.1]
  def change
    add_column :batches, :details, :jsonb
  end
end
