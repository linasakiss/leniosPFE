#Products
finished_product = Product.create(name: 'Orange and mango Juice 250 ml', quantity: 1, is_final_product: true)
finished_product.picture.attach(io: File.open(File.join(Rails.root,'db/seeds/files/education/orange_mango_juice.png')), filename: 'orange_mango_juice')

mixed_juice = Product.create(name: 'Mixed Juice', is_component: true, is_semi_finished: true ) 
mixed_juice.picture.attach(io: File.open(File.join(Rails.root,'db/seeds/files/education/mixed_juice.jpeg')), filename: 'mixed_juice')

orange = Product.create(name: 'orange', is_component: true, is_semi_finished: false ) 
orange.picture.attach(io: File.open(File.join(Rails.root,'db/seeds/files/education/orange.jpeg')), filename: 'orange')

mango = Product.create(name: 'mango', is_component: true, is_semi_finished: false ) 
mango.picture.attach(io: File.open(File.join(Rails.root,'db/seeds/files/education/mango.jpeg')), filename: 'mango')

bouchon = Product.create(name: 'Bouchon', is_component: true, is_semi_finished: true ) 
bouchon.picture.attach(io: File.open(File.join(Rails.root,'db/seeds/files/education/bouchon.jpeg')), filename: 'bouchon')

bouteille = Product.create(name: 'Bouteille 250 ml', is_component: true, is_semi_finished: true, reference: 'B250ML' ) 
bouteille.picture.attach(io: File.open(File.join(Rails.root,'db/seeds/files/education/bottle.jpg')), filename: 'bottle')

etiquette = Product.create(name: 'Etiquette Orange and mango 250 ml', is_component: true, is_semi_finished: true )
etiquette.picture.attach(io: File.open(File.join(Rails.root,'db/seeds/files/education/etiquette.jpg')), filename: 'etiquette')

#operations
op_remplissage = Operation.create(name:'Remplissage & Conditionnement', product_id: finished_product.id) 
op_mixage = Operation.create(name:'Mixage', product_id: mixed_juice.id )

#machines
m_remplissage = Machine.create(name:'Station Remplissage', description:'the final operation machine') 
m_mixage = Machine.create(name:'Station Mixage', description:'Mix the needed fruits')

#operation_machines
OperationsMachine.create(operation_id: op_remplissage.id ,machine_id: m_remplissage.id, batch_duration:1, batch_size:100)
OperationsMachine.create(operation_id: op_mixage.id ,machine_id: m_mixage.id, batch_duration:1, batch_size:50)

#Associations of the final product 
Association.create(component_id: mixed_juice.id, final_product_id: finished_product.id, proportion: 0.25 , unit:'L')
Association.create(component_id: bouchon.id, final_product_id: finished_product.id, proportion: 1)
Association.create(component_id: bouteille.id, final_product_id: finished_product.id, proportion: 1)
Association.create(component_id: etiquette.id , final_product_id: finished_product.id, proportion: 1) 

#Associations of the semi product : Mixed Juice
Association.create(component_id: orange.id, final_product_id: mixed_juice.id, proportion: 0.86 , unit:'kg', wastable: true)
Association.create(component_id: mango.id , final_product_id: mixed_juice.id , proportion: 0.14, unit:'kg', wastable: true)
