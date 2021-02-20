class AddLocalToCompanies < ActiveRecord::Migration[5.2]
  def change
    add_column :companies, :locale_lang, :string, default: 'fr'
  end
end
