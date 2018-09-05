class UpdateCreatedAtToDateTransactions < ActiveRecord::Migration[5.2]
  def up
    Production.all.each do |production|
      production.update(date: production.created_at)
    end
  end

  def down
    Production.all.each do |production|
      production.update(date: nil)
    end
  end
end
