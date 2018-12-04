class Company < ApplicationRecord
  EXCLUDED_SUBDOMAINS = %w[admin www administrator admins owner insights inception].freeze

  validates_exclusion_of :subdomain, in: EXCLUDED_SUBDOMAINS,
                                     message: "n'est pas autorisé. veuillez choisir un autre sous-domaine"

  validates_format_of :subdomain, with: /\A[\w\-]+\Z/i, allow_blank: true,
                                  message: "n'est pas autorisé. veuillez choisir un autre sous-domaine"

  validates :subdomain, presence: true, uniqueness: true
  validates :name, presence: true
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

  def employee?(user)
    return false if user.blank?
    !!employees.find_by(id: user.id)
  end
end
