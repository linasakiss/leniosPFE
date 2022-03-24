class AddMetaParamsToTransactions < ActiveRecord::Migration[5.2]
  def change
    add_column :transactions, :batch_id, :bigint, index: true
    add_column :transactions, :meta_params, :jsonb, null: false, default: '{}'
  end
end
