# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the rails db:seed command (or created alongside the database with db:setup).
#
# Examples:
#
#   movies = Movie.create([{ name: 'Star Wars' }, { name: 'Lord of the Rings' }])
#   Character.create(name: 'Luke', movie: movies.first)
default = CompanyType.find_or_create_by(name: 'autre', ordering: true, manufacturing: true, stock: true, expenses: true, portals: true)
CompanyType.find_or_create_by(name: 'customer', ordering: false, manufacturing: false, stock: false, expenses: false)

education_company = CompanyType.find_or_create_by(name: 'education', ordering: true, manufacturing: true, stock: true, expenses: true, portals: true)

dummy_company = Company.find_or_create_by(subdomain: 'dummy', name: 'Dummy Company', description: 'un example de societe')
dummy_company.update(company_type: default) if dummy_company.company_type.nil?

Apartment::Tenant.switch(dummy_company.subdomain) do
  User.create(email: 'dummy@company.com', password: 'test1234', firstname: 'Dummy', lastname: 'Man', company_id: dummy_company.id)
end

Adminuser.create(email: 'mehdi@blockbrains.solutions', password: 'test1234')
Adminuser.create(email: 'amine@blockbrains.solutions', password: 'test1234')
