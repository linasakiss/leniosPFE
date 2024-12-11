FactoryBot.define do
  # factories/stock_picking.rb
  factory :stock_picking do
    product { FactoryBot.create(:product) }
    uuid { SecureRandom.uuid }
    origin_location { FactoryBot.create(:warehouse) }
    quantity { 100 }
    remaining_quantity { 100 }
    status { 'open' }

    trait :from_order do
      origin_document { FactoryBot.create(:order) }
      origin_document_type { 'Order' }
    end
  end

  factory :stock_picking_from_wo, class: 'StockPicking' do
    product { create(:raw_material) }
    uuid { SecureRandom.uuid }
    origin_location { create(:warehouse) }
    quantity { 10.0 }
    remaining_quantity { 10.0 }
    status { 'open' }
    destination_location_type { 'Machine' }

    trait :from_workorder do
      origin_document { create(:workorder) }
      origin_document_type { 'Workorder' }
    end
  end

  factory :stock_picking_from_production, class: 'StockPicking' do
    product { create(:raw_material) }
    uuid { SecureRandom.uuid }
    quantity { 10.0 }
    remaining_quantity { quantity }
    status { 'open' }
    origin_location_type { 'Machine' }
    origin_location_id { nil }

    trait :from_production do
      association :origin_document, factory: :production
      origin_document_type { 'Production' }
      origin_location_id { origin_document.machine_id }
    end
  end

  FactoryBot.define do
    factory :stock_picking_from_delivery_note, class: 'StockPicking' do
      product { create(:product) }
      uuid { SecureRandom.uuid }
      quantity { 10.0 }
      remaining_quantity { quantity }
      status { 'open' }
      origin_location_type { 'Warehouse' }

      trait :from_delivery_note do
        association :origin_document, factory: :delivery_note
        origin_document_type { 'DeliveryNote' }
        origin_location_id { origin_document.warehouse_id }
      end
    end
  end

  FactoryBot.define do
    factory :stock_pickings, class: 'StockPicking' do
      product { create(:product) }
      uuid { SecureRandom.uuid }
      quantity { 100.0 }
      remaining_quantity { quantity }
      status { 'open' }

      trait :from_warehouse do
        origin_location_type { 'Warehouse' }
        origin_location { create(:warehouse) }
        destination_location_type { 'Machine' }
        destination_location { create(:machine) }
      end

      trait :from_machine do
        origin_location_type { 'Machine' }
        origin_location { create(:machine) }
        destination_location_type { 'Warehouse' }
        destination_location { create(:warehouse) }
      end

      trait :from_user do
        association :origin_document, factory: :user
        origin_document_type { 'User' }
      end
    end
  end
end
