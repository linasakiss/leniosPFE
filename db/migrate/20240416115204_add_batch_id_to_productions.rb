class AddBatchIdToProductions < ActiveRecord::Migration[6.1]
  def change
    add_reference :productions, :batch, null: true, foreign_key: true
  end
end
