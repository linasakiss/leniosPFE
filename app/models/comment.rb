class Comment < ApplicationRecord
  belongs_to :company
  belongs_to :portal_order, optional: true
  belongs_to :order, optional: true
  belongs_to :portal, optional: true
  belongs_to :portal_user, optional: true
  belongs_to :user, optional: true

  validates :content, presence: true
end
