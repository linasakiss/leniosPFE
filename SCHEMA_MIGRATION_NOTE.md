# Bivision DB Architecture Migration

### 1. Analyse

1. Dependency Models
- [x] User
- [x] Customer
- [x] Association
- [x] Delivery_note
- [x] Machine
- [x] Order
- [x] Product
- [x] Price
- [x] Transaction
- [x] Production
- [x] Warehouse
- [x] Warehouse Product
- [x] Workorder

3. Manual Test

- [ ] Adding a Warehouse
- [ ] Show a Warehouse
- [ ] Warehouse index has worhouses a Warehouse
- [ ] Adding product from Warehouse show
- [ ] Removing Product from Warehouse show
- [ ] Transfer Product from Warehouse show
- [ ] Adding delivery Note from warehouse show
- [ ] Adding a Product( matière premiére) from products
- [ ] Adding a Product ( produit finit fini) from products
- [ ] Adding quantity  to a warehouse from Products index
- [ ] Removing quantity to a warehouse from Products index
- [ ] Adding Buy price/sell price to a product from product show
- [ ] Adding Matière premiere to a Product
- [ ] Editing Transaction from Product show
- [ ] Adding a delivery note from Delivery note index
- [ ] Adding order from tableau de commandes
- [ ] Adding order from order index
- [ ] Adding customer from customers index
- [ ] Showing /Editing/Editing a customer
- [ ] Company creation from admin
- [ ] Adding a new machine from machines index
- [ ] Show a machine from machines index
- [ ] Editing a machine from her show
- [ ] Adding a new production from productions index
- [ ] Launch a production from production board
- [ ] Stop a production from production board
- [ ] Duplicate a production from board
- [ ] User index shows users in the table
- [ ] Adding User to the company from users index
- [ ] user login | User
- [ ] verfify tenant existance on pgAdmin
- [ ] verfify uuid field existance on pgAdmin public schema
- [ ] manage users from admin panel



### 2. Migration steps
1. Migrate DB to add uuids
    - [ ] rake db:migrate

2. Rake Tasks
    - [ ]  1)`rake db_architecture_migration:create_existing_companies_tenant`
    - [ ]  2)`rake db_architecture_migration:migrate_users`
    - [ ]  3)`rake db_architecture_migration:migrate_warehouses`
    - [ ]  4)`rake db_architecture_migration:migrate_products`
    - [ ]  5)`rake db_architecture_migration:migrate_assosiations`
    - [ ]  6)`rake db_architecture_migration:migrate_warehouse_products`
    - [ ]  7)`rake db_architecture_migration:migrate_customers`
    - [ ]  8)`rake db_architecture_migration:migrate_orders`
    - [ ]  9)`rake db_architecture_migration:migrate_delivery_notes`
    - [ ]  10)`rake db_architecture_migration:migrate_machines`
    - [ ]  11)`rake db_architecture_migration:migrate_prices`
    - [ ]  12)`rake db_architecture_migration:migrate_workorders`
    - [ ]  13)`rake db_architecture_migration:migrate_productions`
    - [ ]  14)`rake db_architecture_migration:migrate_transactions`


#### Related Tests for each step
1. - [ ] verfify uuid field existance on pgAdmin public schema
2.
1)
- [ ] verfify tenant existance on pgAdmin
2)
- [ ] user login | User
- [ ] User index shows users in the table
- [ ] Adding User to the company from users index
- [ ] manage users from admin panel
3)
- [ ] Warehouse index has warhouses
- [ ] Show a Warehouse
- [ ] Adding a Warehouse
- [ ] Editing a Warehouse
4)
- [ ] Adding a Product( matière premiére) from products
- [ ] Adding a Product ( matière fini) from products
- [ ] Adding Matière premiere to a Product

5)
- [ ] Detect if a  final Product has his Primary Product

6)
- [ ] Adding product from Warehouse show
- [ ] Removing Product from Warehouse show
- [ ] Transfer Product from Warehouse show

7)
- [ ] Adding customer from customers index
- [ ] Showing /Editing/Editing a customer

8)
- [ ] Adding order from tableau de commandes
- [ ] Adding order from order index

9)
- [ ] Adding a delivery note from Delivery note index
- [ ] View a delivery note

10)
- [ ] Adding a new machine from machines index
- [ ] Show a machine from machines index
- [ ] Editing a machine from her show

11)
- [ ] Adding Buy price/sell price to a product from product show

12)
- [ ] Adding a new WorkOrder
- [ ] Editing A WorkOrder

13)
- [ ] Adding a new production from productions index
- [ ] Launch a production from production board
- [ ] Stop a production from production board

14)
- [ ] Editing Transaction from Product show
- [ ] Transfer Product from Warehouse show




### 4. Process Refinement


### 5. Migration Production
