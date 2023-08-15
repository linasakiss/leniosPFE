class UpdateUuidInBatchGroup < ActiveRecord::Migration[6.1]
  def up
    change_column :batch_groups, :uuid, :uuid, default: 'uuid_generate_v4()', null: false
    add_index :batch_groups, :uuid, unique: true
  end

  def down; end
end
