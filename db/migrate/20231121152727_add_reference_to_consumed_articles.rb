class AddReferenceToConsumedArticles < ActiveRecord::Migration[6.1]
  def change
    add_column :consumed_articles, :reference, :string
  end
end
