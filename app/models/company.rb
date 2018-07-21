class Company < ApplicationRecord
  EXCLUDED_SUBDOMAINS = %w(admin www administrator admins owner insights inception)

  validates_exclusion_of :subdomain, in: EXCLUDED_SUBDOMAINS,
    message: "n'est pas autorisé. veuillez choisir un autre sous-domaine"

  validates_format_of :subdomain, with: /\A[\w\-]+\Z/i, allow_blank: true,
    message: "n'est pas autorisé. veuillez choisir un autre sous-domaine"

  validates :subdomain, presence: true, uniqueness: true

  before_validation do
    self.subdomain = subdomain.to_s.downcase
  end

  has_and_belongs_to_many :users, join_table: 'company_users'

end
