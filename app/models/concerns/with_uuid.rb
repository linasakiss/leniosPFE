module WithUUID
  extend ActiveSupport::Concern

  included do
    after_initialize -> { set_uuid }
  end

  def set_uuid
    return unless respond_to? :uuid
    return if uuid.present?

    self.uuid = SecureRandom.uuid
  end
end
