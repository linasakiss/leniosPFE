class SubscriptionType < ApplicationRecord
  include Storext.model

  has_many :subscriptions
  store :data, coder: JSON

  store_attributes :data do
    max_orders Integer, Default: 0
    max_productions Integer, Default: 0
    max_warehouse_transactions Integer, Default: 0
    max_portals Integer, Default: 0
  end
end
