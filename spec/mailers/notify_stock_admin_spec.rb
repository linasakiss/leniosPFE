require 'rails_helper'

RSpec.describe NotifyStockAdmin, type: :mailer do
  include SpecHelpers
  def create_batch
    Apartment::Tenant.switch(@current_company.subdomain) do
      @tp1 = create(:inbound_transaction, product: @association1.component, quantity: 1000, warehouse: @warehouse).tap do |transaction|
        transaction.update_column(:batch_id, create(:batch, product: transaction.product, quantity: transaction.quantity).id)
      end
    end
  end
  before do
    setup_account
    setup_account_and_sign_in
    @company = @current_company
    seed_warehouse
    seed_warehouse_products
    @user.add_role(:stock_admin)
    Apartment::Tenant.switch(@current_company.subdomain) do
      @components = Array.new(2) { |index| create(:raw_material, name: "component-#{index + 1}") }
      @association1 = seed_association(component_id: @components.first.id, final_product_id: @product.id, proportion: 2, wastable: false, variable_consumption: false, unit: 'pcs')
      create_batch
    end
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  describe 'instructions' do
    it 'Sends Email When Stock DLC ends' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        @mail = NotifyStockAdmin.stock_admin(@user.id, @tp1.id).deliver_now
        expect(@mail.subject).to eq("Date d'expiration du lot")
        expect(@mail.to).to eq([@user.email])
      end
    end
  end
end
