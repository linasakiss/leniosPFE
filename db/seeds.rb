# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the rails db:seed command (or created alongside the database with db:setup).
#
# Examples:
#
#   movies = Movie.create([{ name: 'Star Wars' }, { name: 'Lord of the Rings' }])
#   Character.create(name: 'Luke', movie: movies.first)
default = CompanyType.find_or_create_by(name: 'autre', ordering: true, manufacturing: true, stock: true, expenses: true)

bepack = Company.find_or_create_by(subdomain: 'bepack', name: 'Bepack Sarl', description: 'fabrication de tubes en carton')
bepack.update(company_type: default) if bepack.company_type.nil?
bepack.employees.create(email: 'amine.belkhiria@yahoo.fr', password: 'test1234')

dummy_company = Company.find_or_create_by(subdomain: 'dummy', name: 'Dummy Company', description: 'un example de societe')
dummy_company.update(company_type: default) if dummy_company.company_type.nil?
dummy_company.employees.create(email: 'dummy@company.com', password: 'test1234')

Adminuser.create(email: 'mehdi@blockbrains.solutions', password: 'test1234')
Adminuser.create(email: 'amine@blockbrains.solutions', password: 'test1234')


 Company.all.each do |company|
      users = company.employees
      users.each do |user|
      user = user.dup
    end
end