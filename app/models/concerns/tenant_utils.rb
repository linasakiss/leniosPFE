module TenantUtils
  def current_company
    @current_company ||= Company.find_by(subdomain: Apartment::Tenant.current)
  end
end
