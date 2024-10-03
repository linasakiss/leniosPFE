class CompanyType < ApplicationRecord
  has_many :companies, dependent: :nullify
  validates :name, presence: true

  def customer?
    name == 'customer'
  end

  def available_roles
    Role.all.map do |role|
      role if role.name == 'administrator' || send(roles_module_mapping[role.name.to_sym])
    rescue TypeError
      next
    end.compact
  end

  def roles_module_mapping
    {
      production_admin: 'manufacturing',
      quality_admin: 'quality_control',
      orders_admin: 'ordering',
      stock_admin: 'stock',
      production: 'manufacturing',
      orders: 'ordering',
      stock: 'stock',
      finances: false,
      supply: 'supply',
      portals: 'portals',
      read_only: 'manufacturing'
    }
  end
end
