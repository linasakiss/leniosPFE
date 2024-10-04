class AddControlTypeQualityCheck < ActiveRecord::Migration[6.1]
  def change
    add_column :quality_checks, :control_type, :string unless column_exists? :quality_checks, :control_type
  end
end
