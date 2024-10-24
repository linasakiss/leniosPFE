class OriginDocument < ApplicationRecord
  belongs_to :documentable, polymorphic: true
end
