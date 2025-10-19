class AddLossRateToConsumedArticles < ActiveRecord::Migration[6.1]
  def change
    add_column :consumed_articles, :loss_rate, :float
  end
end
