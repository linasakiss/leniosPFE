class Integration < ApplicationRecord
  include Storext.model

  enum status: { desactivated: 0, active: 1 }

  store :connection_paramaters, coder: JSON
end
