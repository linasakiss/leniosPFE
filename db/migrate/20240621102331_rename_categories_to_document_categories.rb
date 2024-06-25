class RenameCategoriesToDocumentCategories < ActiveRecord::Migration[6.1]
  def change
    rename_table :categories, :document_categories
  end
end
