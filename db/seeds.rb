# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the rails db:seed command (or created alongside the database with db:setup).
#
# Examples:
#
#   movies = Movie.create([{ name: 'Star Wars' }, { name: 'Lord of the Rings' }])
#   Character.create(name: 'Luke', movie: movies.first)

bepack = Company.find_or_create_by(subdomain: 'bepack', name: 'Bepack Sarl', description: 'fabrication de tubes en carton')
bepack.employees.create(email: 'amine.belkhiria@yahoo.fr', password: 'test1234')

dummy_company = Company.find_or_create_by(subdomain: 'dummy', name: 'Dummy Company', description: 'un example de societe')
dummy_company.employees.create(email: 'dummy@company.com', password: 'test1234')

sastra = Company.find_or_create_by(subdomain: 'sastra', name: 'satstra', description: 'energie solaire pour tous')
sastra.employees.create(email: 'sastraenergy@yahoo.com', password: 'test1234', firstname: 'Issam', lastname: 'khedhiri')
