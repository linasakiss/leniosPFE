class CreateIntegrations < ActiveRecord::Migration[5.2]
  def change
    create_table :integrations do |t|
      t.string :type, null: false
      t.jsonb :connection_paramaters, :jsonb, null: false, default: '{}'
      t.integer :status, default: 0

      t.timestamps
    end
  end
end
