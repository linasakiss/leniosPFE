class AddUserWeightToProductions < ActiveRecord::Migration[6.1]
  def change
    add_column :productions, :user_weight, :string, default: ''
  end
end
