class AddBatchGroupIdToPackagings < ActiveRecord::Migration[6.1]
  def change
    add_reference :packagings, :batch_group, foreign_key: true
    add_reference :batches, :batch_group, foreign_key: true
  end
end
