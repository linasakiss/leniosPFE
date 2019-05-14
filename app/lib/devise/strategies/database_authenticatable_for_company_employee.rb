module Devise
  module Strategies
    class DatabaseAuthenticatableForCompanyEmployee < Authenticatable
      def authenticate!
        resource = valid_password? && mapping.to.find_for_database_authentication(authentication_hash)
        hashed = false

        if validate(resource){ hashed = true; resource.valid_password?(password) } &&
          #  custom_validate(resource)
          resource.after_database_authentication
          success!(resource)
        end

        mapping.to.new.password = password if !hashed && Devise.paranoid
        fail(:not_found_in_database) unless resource
      end

      def custom_validate(resource)
        company = set_company
        return false if company.blank?
        company.employee?(resource)
      end

      def set_company
        return Company.find_by(subdomain: request.subdomain.gsub('.bivision-stage', '')) if Rails.env.staging?
        Company.find_by(subdomain: request.subdomain)
      end
    end
  end
end
