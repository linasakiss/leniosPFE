class AddIsSemiFinishedToProducts < ActiveRecord::Migration[5.2]
  def change
    add_column :products, :is_semi_finished, :boolean
  end
end
