class Function < ApplicationRecord
  scope :undeleted_function, -> { where(deleted: false) }
  scope :deleted_function, -> { where(deleted: true) }

  def soft_delete
    update(deleted: true)
    update(name: "#{name} (function_deleted) ")
  end
end
