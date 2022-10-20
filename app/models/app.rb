class App < ApplicationRecord
  include WithUUID

  belongs_to :user
  has_many :transactions, as: :transactorable, dependent: :destroy
  has_many :orders, as: :ordered_by, dependent: :nullify

  before_create :set_api_key
  before_create :set_encrypted_password
  after_create :generate_access_token

  def set_api_key
    self.api_key = SecureRandom.hex(16)
  end

  def set_encrypted_password
    self.encrypted_password = SecureRandom.hex(16)
  end

  def generate_access_token
    self.access_token = Base64.encode64("#{api_key}:#{encrypted_password}")
    save
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('name ilike :search', search: "%#{params[:search].strip}%")
    end

    result
  end
end
