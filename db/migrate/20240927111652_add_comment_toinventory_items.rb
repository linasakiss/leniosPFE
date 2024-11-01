class AddCommentToinventoryItems < ActiveRecord::Migration[6.1]
  def change
    add_column :inventory_items, :comment, :string
  end
end
