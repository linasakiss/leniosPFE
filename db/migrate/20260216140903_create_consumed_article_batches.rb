class CreateConsumedArticleBatches < ActiveRecord::Migration[6.1]
  def change
    create_table :consumed_article_batches do |t|
      t.references :consumed_article, null: false, foreign_key: true
      t.references :batch, null: false, foreign_key: true
      t.float :quantity

      t.timestamps
    end
    add_index :consumed_article_batches, %i[consumed_article_id batch_id], unique: true, name: 'index_consumed_article_batches_unique'
  end
end
