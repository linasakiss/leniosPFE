class DestinationLocation < ApplicationRecord
  belongs_to :documentable, polymorphic: true
end
