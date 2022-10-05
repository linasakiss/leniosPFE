## Odoo Ruby Client Docs

This Odoo ruby client offers an ActiveRecord simlar api to interact with odoo XMLRPC web services

### Usage

#### Using the models

**Important:** in Leanios Odoo integration needs to be configured from menu configuration > Integrations/ Apps before being able to use the models

Integrated Models / Objects:

| Object        | Model (in leanios)| Client Model |
| ------------- |:-------------:| -----:|
| product.template     | Product | Integrations::Odoo::Models::Product |
| mrp.bom     | (Nomenclature)      |   Integrations::Odoo::Models::Bom |
| mrp.bom.line  | Association     |    Integrations::Odoo::Models::BomLine |
| mrp.production | Workorder   |    Integrations::Odoo::Models::ManufacturingOrder |
| stock.scrap  | Waste     |   Integrations::Odoo::Models::Scrap |
| sale.order  | Order      |    Integrations::Odoo::Models::SaleOrder |
| sale.order   | DemandLineItem      |    Integrations::Odoo::Models::SaleOrderItem|

#### Find

Find and object by its odoo ID

```
Integrations::Odoo::Models::Product.find(id)
```
Find and object by any odoo attribute. returns the first found

```
Integrations::Odoo::Models::Product.find_by(name: 'Article 1')
```


#### List

Find a list of objects by one or multiple attributes

```
Integrations::Odoo::Models::Product.where(weight: 1, list_price: 2.0)
```

#### List

Create an object

```
product = Integrations::Odoo::Models::Product.create(name: 'Product 2', weight: 1.3, barcode: '123128310983')
```

Update an object

```
product.update(name: 'Product 2 new name', barcode: '324224242')
```

### Models callbacks

Leanios model callbacks may trigger synchronisations with odoo the following models have callbacks that are documented below

#### Workorder
**after_update**
- Updates the `qty_producing` of ManufacturingOrder (mrp.production) in Odoo

#### Waste
**after_create**
- Declares / creates a Scrap (stock.scrap) in Odoo

**after_update**
- Updates `scrap_qty` of Scrap (stock.scrap) in Odoo

#### Implemented Flows

##### Sync Product

Flow direction:

*Odoo => Leanios*
*product.template => Product*

Flow execution:

```
Integrations::Odoo::SyncProduct.new(current_company).call(product)
```
*`product` should be an odoo product ID as integer or an instance of Integrations::Odoo::Models::Product*

Synchronised attributes:
| Odoo Field        | Leanios attribute|  
| ------------- |:-------------:|
| id    | reference | 
| name    | name      |   
| barcode  | code     | 
| weight | weight   |  
| qty_available | quantity     | 
| used_in_bom_count and bom_count > 0 | is_semi_finished      |    I
| bom_count > 0   | is_final_product      |    
| else   | is_Componen      |

##### Sync Bom (Nomenclature)

Flow direction:

*Odoo => Leanios*
*mrp.bom.line => Association*
*product.template => Product*

*Important*: Since leanios does not support yet multi BoMs, only the first odoo BoM will be synchronised

Flow execution:

```
Integrations::Odoo::SyncBom.new(current_company).call(leanios_product)
```
*`leanios_product` should be a leanios Product instance with `reference` populated with odoo product_id*

1) Synchronises the components as products if they dont exist
2) Synchronises the bom.lines as Associations

Synchronised attributes:
| Odoo Field        | Leanios attribute|  
| ------------- |:-------------:|
| bom_line.product_id  | component    | 
| bom.product_id  |  final_product | 
| product_qty    | proportion | 
| 'pcs'    | unit      |   

##### Sync Manufacturing Order

Flow direction:

*Odoo => Leanios*
*mrp.production => Order (internal)*
*mrp.production => Workorder*
*product.template => Product*


Flow execution:

```
Integrations::Odoo::SyncBom.new(current_company).call
```


1) Synchronises the product if it doesn't exist
2) Sync BOM to leanios
2) Synchronises the workorder


Synchronised attributes:
| Odoo Field        | Leanios attribute|  
| ------------- |:-------------:|
| id  | Order.reference    |
| name    | order.note | 
| date_planned_start  |  order.duedate | 
| product_id   | workorder.product | 
| product_qty  | workorder.quantity | 

    

### Contribution

#### Add another model/object to the client

1. Create a class for the model in `integrations/odoo/models/new_model.rb`

The class should inherit from base

```
module Integrations
  module Odoo
    module Models
      class NewModel < Base
      end
    end
  end
end
```

2. Define the object_name of Odoo.

 *You can find them out in odoo URLs (when using it in browser) or when enabling developer mode in odoo and hovering attributes*

```
module Integrations
  module Odoo
    module Models
      class NewModel < Base
        def self.object_name
          'new.model'
         end
      end
    end
  end
end
```
3. Define the attributes of the object that need to be read by the client

```
ATTRIBUTES = %w[id name barcode weight].freeze
attr_accessor(*ATTRIBUTES)
```

4. Add your model local methods if you need to

The following is an example of a minimal configuration of an odoo Model

```
module Integrations
  module Odoo
    module Models
      class NewModel < Base
        ATTRIBUTES = %w[id name barcode weight].freeze
        attr_accessor(*ATTRIBUTES)

        def self.object_name
          'new.model'
         end
      end
    end
  end
end
```

5. Update this docs

#### Add a callback in leanios 

TODO

