class AddPartialUniqueIndexToReferenceInMachines < ActiveRecord::Migration[6.1]
  def change
      remove_index :machines, :reference

      add_index :machines, :reference, unique: true, where: 'reference IS NOT NULL'
  end
end
