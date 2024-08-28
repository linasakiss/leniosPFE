class AddCheckableToQualityChecks < ActiveRecord::Migration[6.1]
  def change
    add_reference :quality_checks, :checkable, polymorphic: true
  end
end
