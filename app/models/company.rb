class Company < ApplicationRecord
  include WithUUID

  EXCLUDED_SUBDOMAINS = %w[admin www administrator admins owner insights inception docs documentation].freeze

  validates_exclusion_of :subdomain, in: EXCLUDED_SUBDOMAINS,
                                     message: "n'est pas autorisé. veuillez choisir un autre sous-domaine"

  validates_format_of :subdomain, with: /\A[\w\-]+\Z/i, allow_blank: true,
                                  message: "n'est pas autorisé. veuillez choisir un autre sous-domaine"

  validates :subdomain, presence: true, uniqueness: true
  validates :name, presence: true
  validates :subscription, presence: false

  before_validation do
    self.subdomain = subdomain.to_s.downcase
  end

  has_and_belongs_to_many :employees, class_name: 'User', join_table: 'company_users'
  has_many :products, dependent: :destroy
  has_many :warehouses, dependent: :destroy
  has_many :customers, dependent: :destroy
  has_many :orders, dependent: :destroy
  has_many :machines, dependent: :destroy
  has_many :workorders, dependent: :destroy
  has_many :productions, dependent: :destroy
  has_many :delivery_notes, dependent: :destroy
  belongs_to :company_type
  has_many :subscriptions, dependent: :destroy
  has_one_attached :logo

  after_create :create_tenant, :create_roles

  def employee?(user)
    return false if user.blank?

    !!employees.find_by(id: user.id)
  end

  def create_tenant
    Apartment::Tenant.create(subdomain)
  end

  def create_roles
    ROLES.each do |role|
      Role.create(name: role)
    end
  end
end
