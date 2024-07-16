class AddPackagingToProductions < ActiveRecord::Migration[6.1]
  def change
    add_reference :productions, :packaging, null: true, foreign_key: true
  end
end
