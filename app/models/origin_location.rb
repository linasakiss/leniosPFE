class OriginLocation < ApplicationRecord
  belongs_to :documentable, polymorphic: true
end
