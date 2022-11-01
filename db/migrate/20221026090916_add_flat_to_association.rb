class AddFlatToAssociation < ActiveRecord::Migration[5.2]
  def change
    add_column :associations, :flat, :bool
    add_column :workorders, :consumed_article_id, :jsonb, null: false, default: []
  end
end
