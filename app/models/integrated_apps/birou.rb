class Birou < Integration
  validate :token_is_working_and_company_hash_saved

  store_attributes :connection_paramaters do
    token String, default: ''
    birou_company_hashed_id String, default: ''
  end

  def token_is_working_and_company_hash_saved
    comapny_hashed_id = Integrations::Birou::Client.new(token).application.dig('data', 'companies')&.first
    if comapny_hashed_id
      self.birou_company_hashed_id = comapny_hashed_id
    else
      errors.add(:token, :not_valid)
      false
    end
  end
end
