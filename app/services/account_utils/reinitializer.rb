module AccountUtils
  class Reinitializer
    MODELS_TO_DESTROY = %w[Production AllocatedProduct App Association ConsumedArticle Customer DeliveryNote DemandLineItem DowntimeIssue Downtime DowntimesWorkorder DraftCompany Goal InventoryItem Inventory Workorder OperationsMachine Order Price ProductCategory ProductsCategory Supplier Transaction Batch WarehousesProduct Warehouse Waste Machine Operation Product].freeze

    def initialize(current_company)
      @current_company = current_company
    end

    def call
      Apartment::Tenant.switch(@current_company.subdomain) do
        destroy_old_data
        seed_basic_data
      end
    end

    def seed_basic_data
      Apartment::Tenant.switch(@current_company.subdomain) do
        load 'db/seeds/education.rb'
      end
    end

    def destroy_old_data
      destroy_users
      destroy_other_models
    end

    private

    def destroy_users
      @users = User.undeleted_user.without_role(:administrator)
      @users.delete_all
    end

    def destroy_other_models
      MODELS_TO_DESTROY.each do |model|
        model.constantize.delete_all
      end
    end
  end
end
