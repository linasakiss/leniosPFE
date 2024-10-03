class AddControlTypeQualityCheck < ActiveRecord::Migration[6.1]
  def change
    add_column :quality_checks, :control_type, :string
  end
end
