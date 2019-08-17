class PartnerRequest < ApplicationRecord
  enum status: %w[pending contacted account_created rejected]

end
