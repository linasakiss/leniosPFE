module Generator
  class Subdomain
    def self.random
      SecureRandom.uuid.split('-')[0]
    end
  end
end
