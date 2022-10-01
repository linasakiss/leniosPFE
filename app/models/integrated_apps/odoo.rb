class Odoo < Integration
  validate :auth_is_working_and_uid_saved

  api_key = "de14a8e1528e47666ece620457deaa10feb155f4"
  api_key2 = '9ca515ecc9dfcf95d89afcb67406d067a25f8070'

  store_attributes :connection_paramaters do
    url String, default: ''
    db String, default: ''
    username String, default: ''
    password String, default: ''
    uid Integer, default: ''
  end

  def auth_is_working_and_uid_saved
    uid = Integrations::Odoo::Client.new(url, db, username, password).authenticate
    if uid
      self.uid = uid
    else
      errors.add(:password, :not_valid)
      false
    end
  rescue RuntimeError
    errors.add(:url, :not_valid)
    false
  end
end
