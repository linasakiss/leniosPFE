Rails.application.routes.draw do
  use_doorkeeper
  devise_for :adminusers, skip: [:registrations], controllers: {
    sessions: 'adminusers/sessions'
    # passwords: 'adminusers/passwords'
  }

  devise_for :users, skip: [:registrations], controllers: {
    sessions: 'users/sessions',
    passwords: 'users/passwords',
    unlocks: 'users/unlocks'
  }

  draw_async_views_routes

  ######
  # WITHOUT SUBDOMAIN
  ######
  constraints(Constraints::SubdomainNotRequired) do
    ## Frontend (Website)
    get '/', to: redirect("/#{I18n.default_locale}")
    get 'books', to: 'books#index'

    scope '/:locale', constraints: { locale: /(#{BIVISION_AVAILABLE_LANGUAGES.join('|')})/ } do
      root 'frontend/pages#index', as: :frontend_root
      scope module: :frontend do
        get 'who_are_we', to: 'pages#who_are_we'
        get 'cookies_consent', to: 'pages#cookies_consent'
        get 'impressum', to: 'pages#impressum'
        resources :partner_requests, only: %i[new]
      end
    end
  end

  # usecsv importers
  scope module: :frontend do
    resources :usecsv_importers, only: %i[] do
      collection do
        post 'import_products'
        post 'import_portal_order_items'
        post 'import_operators'
        post 'import_machines'
        post 'import_associations'
        post 'import_downtime_issues'
        post 'import_productions'
        post 'import_suppliers'
      end
    end
  end

  ## Admin Panel

  namespace :admin do
    authenticated :adminuser do
      mount DelayedJobWeb, at: '/delayed_job', anchor: false, via: %i[get post]
    end
    get 'dashboard', to: 'pages#index'
    get '/', to: 'pages#index'
    resources :company_types
    resources :subscription_types
    resources :subscriptions
    resources :companies do
      resources :users
      resources :formulas
      get '/production_chart', to: 'companies#production_chart'
      get '/workorder_chart', to: 'companies#workorder_chart'
      get '/transaction_chart', to: 'companies#transaction_chart'
      get '/usage_limits', to: 'companies#usage_limits'
    end
    resources :partner_requests, only: %i[index update]
    resources :adminusers do
      member do
        patch 'update_avatar', constraints: { format: :js }
      end
    end
  end

  ######
  # WITH SUBDOMAIN
  ######
  constraints(Constraints::SubdomainRequired) do
    # Pages
    root 'backend/pages#index'
    get 'operator_page', to: 'backend/pages#operator_page'

    get 'pending_user', to: 'backend/pages#pending_user'

    I18n.available_locales.each do |lcl|
      get "/#{lcl}", to: redirect('/')
    end

    ## PORTAL

    # Portal (Frontend - Customer interface)

    namespace :portal, module: :portal_core do
      scope module: :frontend do
        get ':supplier_subdomain', to: 'portals#show', as: :frontend
        scope ':supplier_subdomain' do
          # get 'cart/:uuid', to: 'cart#show', as: :order_cart
          get 'table_portals', to: 'portals#table_portals'
          get 'new_portal_order_item/:id', to: 'portals#new_portal_order_item', as: :new_portal_order_item
          post 'table_add_to_cart', to: 'portals#add_to_cart'
          post 'add_to_cart', to: 'cart#add_to_cart'
          delete 'remove_from_cart/:portal_order_item_id', to: 'cart#remove_from_cart', as: :remove_order_item
          post 'submit_order/:id', to: 'cart#submit_order', as: :submit_order
        end
      end
    end

    # Portal : (Backend - Portals and portal orders managament - Supplier interface)
    scope module: :portal_core do
      scope module: :backend do
        resources :portals, param: :uuid do
          resources :products, only: %i[new create destroy] do
            member do
              get 'history'
            end
            collection do
              get 'deleted_products', to: 'products#deleted_portal_products', as: :deleted_products
              get 'deleted_product', to: 'products#deleted_portal_product', as: :deleted_product
            end
          end
          resources :users, only: %i[new create destroy] do
            #  get :portal_invitation
            put :portal_invitation
            member do
              get 'history'
            end
            collection do
              get '/deleted_portal_users', to: 'users#deleted_portal_users', as: :deleted_portal_users
              get ':id/deleted_portal_user', to: 'users#deleted_portal_user', as: :deleted_portal_user
            end
          end
          resources :orders, only: [], param: :uuid do
            member do
              put 'confirm'
              put :reject
            end
          end
          member do
            get 'preview'
            get 'history'
          end
          collection do
            get '/deleted_portals', to: 'portals#deleted_portals', as: :deleted_portals
            get 'deleted_portals/uuid', to: 'portals#deleted_portal', as: :deleted_portal
          end
        end
      end
    end

    # Module Inventory (Stock)

    scope module: :stock do
      resources :products_imports, only: %i[new create]
      resources :products, as: 'products_navigator', path: 'articles', only: [:show] do
        collection do
          get 'overview'
        end
      end

      resources :warehouse, only: [] do
        resources :inventories, except: %i[index edit update] do
          resources :inventory_items, only: %i[new create update destroy]
          member do
            put 'confirm'
            get 'generate_inventory_pdf', to: 'inventories#generate_pdf'
            get 'form_pdf_download'
          end
        end
      end

      resources :warehouses_products, only: %i[destroy update]

      resources :batches, only: %i[index show] do
        member do
          get 'print_qr'
          get 'print_local'
          get 'history'
          patch 'update_printer'
          get 'expiration_date'
        end
        collection do
          get :find_batch_by_number
          get :export_excel
        end
      end
      resources :allocated_products, only: %i[create update destroy]
    end

    namespace :stock do
      get 'warehouse/:warehouse_id/alerts', to: 'warehouses#alerts', as: 'alerts_warehouse'
      get 'warehouses/overview', to: 'warehouses#overview'
      get 'generate_warehouse_products_pdf', to: 'warehouses#generate_pdf'
      get 'generate_warehouse_products_xlsx_csv', to: 'warehouses#generate_xlsx_csv'
      get 'operator_view', to: 'operator_view#index'
      get 'operator_view/new_transaction', to: 'operator_view#new_transaction'
      post 'operator_view/transactions', to: 'operator_view#create_transaction'
      get 'operator_view/return_transaction', to: 'operator_view#return_transaction'
      get 'find_by_code', to: 'operator_view#find_by_code'
      get 'find_batch_by_number', to: 'operator_view#find_batch_by_number'
      get 'available_batch_quantity_and_warehouse_id', to: 'operator_view#available_batch_quantity_and_warehouse_id'
      get 'smart_scan', to: 'operator_view#smart_scan'
      get 'find_warehouse_by_id', to: 'operator_view#find_warehouse_by_id'
      get 'find_warehouse_by_uuid', to: 'operator_view#find_warehouse_by_uuid'
      get 'warehouses/next_quality_check', to: 'warehouses#next_quality_check', as: 'next_quality_checks'
    end

    # Backend : Stock managament
    scope module: :backend do
      # Service Worker Routes
      get '/serviceworker.js', to: 'service_worker#service_worker'
      get '/manifest.json', to: 'service_worker#manifest', as: :manifest
      get '/offline.html', to: 'service_worker#offline'

      resources :automation_settings, only: %i[index update]

      resources :companies, only: %i[show edit update] do
        member do
          patch 'update_logo', constraints: { format: :js }
          patch 'update_settings'
          patch 'customized_title'
          get 'costum_update_title'
          get 'reinitialize'
        end
      end

      resources :delivery_notes
      resources :users_imports, only: %i[new create]

      resources :users do
        member do
          patch 'update_roles'
          patch 'update_avatar', constraints: { format: :js }
          patch 'update_password'
          put 'accept'
          put 'decline'
          put 'notify_admins'
          get 'history'
        end
        collection do
          get '/deleted_users', to: 'users#deleted_users', as: :deleted_users
          get ':id/deleted_user', to: 'users#deleted_user', as: :deleted_user
        end
      end

      resources :warehouses do
        post 'create_warehouse_product', on: :member, to: 'products#create_warehouse_product', as: 'create_product'

        resources :transactions do
          member do
            get :history
            patch 'update_quality_status'
            get 'quality_report'
          end
          collection do
            post :handle_quality_submit
            get 'new_quality_and_transfer'
            get 'new_in_place'
            get 'new_quality_control', to: 'transactions#new_quality_control'
            post 'create_quality', to: 'transactions#create_quality'
            get 'quality_check_report/:quality_defect_id', to: 'transactions#quality_check_report', as: :quality_check_report
            get 'quality_check_warehouse/:transaction_id', to: 'transactions#quality_check_warehouse', as: :quality_check_warehouse
            get 'edit_quality_check_report_warehouse/:defect_id', to: 'transactions#edit_quality_check_report_warehouse', as: :edit_quality_check_report_warehouse
            post :update_quality_check_warehouse
            get 'deleted_transactions', to: 'transactions#deleted_transactions', as: :deleted_transactions
            get 'deleted_transaction/:id', to: 'transactions#deleted_transaction', as: :deleted_transaction
          end
        end
      end

      resources :product_categories do
        member do
          patch 'update_picture', constraints: { format: :js }
        end
      end

      resources :apps
      resources :system_locks, only: %i[index update]
      resources :integrations do
        member do
          post :execute_action
          put :activate
          put :deactivate
        end
      end
      resources :quality_defects do
        member { get :quality_defect_type }
      end
      resources :document_categories do
        resources :documents do
          member do
            get 'preview_document_pdf'
          end
        end
      end
      resources :downtime_issues
      resources :custom_properties

      resources :operation_quality_controls, only: [], param: :index do
        member do
          delete '(:id)' => 'operation_quality_controls#destroy', as: ''
          post '/' => 'operation_quality_controls#create'
        end
      end

      resources :alerts do
        collection do
          get :stock_picking_notifications
          get :alerts_recheck
        end
      end
      resources :notifications do
        collection do
          get :warehouse_notification
        end
        member do
          patch :mark_as_read
        end
      end

      resources :products do
        resources :associations, except: %i[index show]

        resources :boms do
          member do
            get 'new_clone'
            post 'clone'

            get 'new_clone_select'
            post 'clone_select'

            get 'activate'
            get 'set_default'
            get 'set_to_draft'
            patch :synchronize
          end
          resources :operations, except: %i[index show] do
            collection do
              get 'new_inplace'
              post 'inplace_create'
            end
            member do
              get 'preview_pdf'
              get 'edit_operation_quality_control'
              get 'new_operation_association'
              post 'create_operation_association'
              get 'edit_operation_association/:id', to: 'operations#edit_operation_association', as: :edit_operation_association
              patch 'update_operation_association/:id', to: 'operations#update_operation_association', as: :update_operation_association
              delete 'destroy_operation_association/:id/', to: 'operations#destroy_operation_association', as: :destroy_operation_association
            end
            collection do
              get 'new_operation_quality_control'
            end
          end
        end
        collection do
          get 'new_inplace'
          post 'inplace_create'
          get 'export_products_with_boms_excel', defaults: { format: :xlsx }
          get :sync_workorder_required_raw_material_stock
        end
        resources :prices
        resources :packagings do
          delete 'destroy_properties', on: :member
        end
        member do
          get 'history_product'
          get 'deleted_products', to: 'products#deleted_products', as: :deleted_products
          get 'deleted_product', to: 'products#deleted_product', as: :deleted_product
          get 'prices/buy/new', to: 'prices#new_buy'
          get 'price_history'
          delete 'destroy_characteristic'
          patch 'update_picture', constraints: { format: :js }
          delete :destroy_picture
          get 'estimation'
          get 'history_associations'
          get 'real_time_stock_check'
        end
      end

      resources :associations, except: %i[index show] do
        member { get :history_association }
        collection do
          get ':product_id/:bom_id/deleted_associations', to: 'associations#deleted_associations', as: 'deleted_items'
          get 'deleted_association', to: 'associations#deleted_association', as: 'deleted_item'
        end
      end
      resources :sensors
      resources :printers
      resources :scales
      resources :energies
      resources :counters
      resources :batch_groups do
        member do
          get 'history'
          get :add_batch
          patch :add_batch
        end
        collection do
          get 'deleted_batch_groups', to: 'batch_groups#deleted_batch_groups', as: :deleted_batch_groups
          get 'deleted_batch_group', to: 'batch_groups#deleted_batch_group', as: :deleted_batch_group
          get 'new_batch_group'
        end
      end
      get 'generate_pdf', to: 'delivery_notes#generate_pdf'
    end

    # Quality Control : Module
    scope module: :quality_managment do
      namespace :quality_control do
        get 'qc_production'
        get 'qc_stock'
        get 'workorder_quality_check_report_product'
        get 'transaction_quality_check_report_product'
        get 'quality_check_report_workorder'
        get 'quality_check_report_transaction'
        get 'charts_production'
        get 'charts_stocks'
        get 'next_quality_checks'
      end
      get 'quality_control/prod_chart/:product_id', to: 'quality_control#prod_chart', as: :prod_chart
      get 'quality_control/stock_chart/:product_id', to: 'quality_control#stock_chart', as: :stock_chart
      resources :machine_details do
        collection do
          get 'quality_details/:machine_id', to: 'quality_control#machine_details', as: :quality_details
          post 'create_quality', to: 'quality_control#create_quality'
          get 'new_quality_control', to: 'quality_control#new_quality_control'
          get 'quality_check_report/:quality_defect_id', to: 'quality_control#quality_check_report', as: :quality_check_report
        end
      end
      resources :warehouse_details do
        collection do
          get '/:warehouse_id/stock_new_quality_control', to: 'quality_control#stock_new_quality_control', as: :stock_quality
          get 'quality_check_report/:quality_defect_id', to: 'quality_control#stock_quality_check_report', as: :quality_check_report
          post 'stock_create_quality', to: 'quality_control#stock_create_quality'
          patch 'update_quality_status/:id', to: 'quality_control#update_quality_status', as: :update_quality_status
        end
      end
    end

    # BI : Module

    namespace :bi do
      get '/', to: 'pages#index'

      namespace :custom_bi do
        resources :dashboards do
          resources :panels
        end
      end

      namespace :reports do
        get 'ordered_produced_delivered'
        get 'orders_per_user'
        get 'orders_per_user_value'
        get 'productions_per_user'
        get 'productions_per_machine'
        get 'productions_per_family'
        get 'monthly_goal_rate'
        get 'daily_production'
        get 'daily_energy'
        get 'ratio_daily_consumed_electricity'
        get 'daily_energy_sensor'
        get 'daily_productions_per_machine'
        get 'topdowntime'
        get 'energy'
        get 'daily_orders_value'
        get :orders_per_customer
        get :orders_per_product
        get :orders_per_user_table
        get :orders_per_user_value_table
        get :orders_per_customer_table
        get :orders_per_product_table
        get :daily_orders_value_table
        get :most_ordered_products
        get :most_ordered_products_table
        get :most_profitable_products
        get :most_profitable_products_table
        post 'daily_productions_per_machine'
      end

      resources :goals, except: [:show] do
        collection do
          get 'history'
          get 'warehouse_in_quantity_goals'
          get 'production_quantity_goals'
          get 'cumulative_goal_rate'
        end
      end

      namespace :stock do
        resources :warehouses, only: [:index] do
          collection do
            get 'transactions'
          end
        end
        resources :qualities, only: [:index] do
          collection do
            get :criteria
            get :defect_quality_checks
          end
          member { get :quality_defects }
        end
      end

      namespace :ordering do
        get 'overview', to: 'orders#overview'
      end

      namespace :manufacturing do
        resources :production_cost, only: [:index] do
          collection do
            get :export_pdf
          end
        end
        resources :products, only: [:index] do
          collection do
            get 'semi_finished'
            get 'productions'
            get :finished_products_pdf
            get :semi_finished_products_pdf
            get :semi_finished_products_xlsx
            get :finished_products_xlsx
          end
        end
        resources :machines, only: [:index] do
          collection do
            get 'downtimes'
            get 'productions'
            get :machines_pdf, defaults: { format: :pdf }
          end
        end
        resources :operator_allocations, only: [:index] do
          get 'charts', on: :collection, to: 'operator_allocations#charts', as: :charts
          get 'operator_allocation/:operator_id', on: :collection, to: 'operator_allocations#operator_allocation', as: :operator_allocation
          get 'pdf', on: :collection, to: 'operator_allocations#pdf', as: :pdf
          get 'export_xlsx', on: :collection, to: 'operator_allocations#export_xlsx', as: :export_xlsx
        end
        resources :operations, only: [:index] do
          collection do
            get 'productions/:operation_id', to: 'operations#operation_productions', as: :operation_productions
            get :export_xlsx
          end
        end
        resources :wastes, only: [:index] do
          collection do
            get :generate_pdf
            get :generate_xlsx
          end
        end
        resources :product_categories, only: [:index] do
          collection do
            get :generate_pdf
            get :generate_xlsx
          end
        end
        resources :wastes, only: [:index]
        resources :maintenance, only: [:index]
        resources :product_categories, only: [:index]
        resources :areas, path: 'area_charts', only: [:index], as: :area_chart
        resources :oee, only: [:index] do
          collection do
            match '/', to: 'oee#index', via: %i[get post], as: :index
            get 'oee_time'
            get :oee_operator
          end

          member do
            get 'machines/:id', to: 'oee#oee_machine', as: :machine
          end
        end

        resources :ooe, only: [:index] do
          collection do
            match '/', to: 'ooe#index', via: %i[get post], as: :index
            get 'ooe_time'
          end
        end
        resources :quality, only: [:index] do
          collection do
            get :generate_pdf
            get :export_xlsx
            get :criteria
            get :defect_quality_checks
          end
          member { get :quality_defects }
        end
        resources :energy do
          collection do
            get :export_pdf
            get :export_xlsx
            get :general_counter_energy, controller: :energy
            get :sensor_energy, controller: :energy
            get :daily_general_counter_energy, controller: :energy
            get :daily_energy_sensor, controller: :energy
            get :ratio_daily_consumed_electricity, controller: :energy
            get :daily_energy_consumption, controller: :energy
            get :daily_sensor_energy
          end
        end
      end
    end

    # Ordering : Orders Management
    scope module: :ordering do
      resources :customers do
        collection do
          get 'new_inplace'
          post 'inplace_create'
        end
      end
      resources :customers_imports, only: %i[new create]
      resources :orders_imports, only: %i[new create]
      resources :orders do
        member do
          put 'set_to_production'
          put 'set_to_pending'
          put 'set_to_stocked'
          put 'set_to_delivered'
          put 'set_to_archived'
          get 'history'
        end
        collection do
          get 'board'
          get 'new_internal'
          get 'production_orders'
          get 'delivered_orders'
          get 'pending_orders'
          get '/deleted_orders', to: 'orders#deleted_orders', as: :deleted_orders
          get '/deleted_order', to: 'orders#deleted_order', as: :deleted_order
          get 'refresh_pending_orders_total'
          get 'refresh_production_orders_total'
        end
      end
    end

    # Supply Module
    scope module: :supply do
      resources :suppliers do
        collection do
          get 'new_inplace'
          post 'inplace_create'
        end
      end
      resources :purchase_orders, only: [], param: :uuid do
        collection do
          get 'board'
          get 'set_foreign_portals'
        end
        member do
          put 'receive'
        end
      end
    end

    # Manufacturing :  Manufacturing Mangement

    scope module: :manufacturing do
      resources :smart_planner, only: %i[index show] do
        member do
          get 'estimated_stock_level_chart'
          patch 'update_workorder'
          patch 'update_demand'
          put 'add_workorder'
          put 'add_demand'
        end
        collection do
          get 'overview'
        end
      end

      resources :machines do
        resources :downtimes, except: %i[index show]
        resources :dashboard_panels
        member do
          get 'dashboard'
          get 'kpi_last_production', to: 'machines#kpi_last_production', as: :panel_kpi
          get 'sensors_value', to: 'machines#sensors_value', as: :panel_sensor_value
          get 'ratio_consumed_energy_per_quantity', to: 'machines#ratio_consumed_energy_per_quantity', as: :panel_ratio_consumed_energy_per_quantity
          get 'energy_sensor', to: 'machines#energy_sensor', as: :panel_energy_sensor
          get 'machine_shape', to: 'machines#machine_shape', as: :panel_machine_shape
          get 'workorder_panel', to: 'machines#workorder_panel', as: :panel_workorder_panel
          get 'quantity_control', to: 'machines#quantity_control', as: :panel_quantity_control
          patch 'update_default_scale'
        end
      end

      # Team / HR Management (Operators only)
      resources :functions, except: %i[index]
      resources :areas
      resources :downtime_categories do
        resources :downtimes, except: %i[index show]
      end
      resources :shifts
      resources :operators
      resources :operator_allocations, except: %i[show]

      resources :teams do
        resources :team_resources
      end

      resources :operators_imports, only: %i[new]
      resources :machines_imports, only: %i[new]
      resources :downtime_issues_import, only: %i[new]

      resources :operator_views, only: [:show], param: :machine_id do
        member do
          put 'to_production/:workorder_id', to: 'operator_views#to_production', as: :to_production
          put 'to_pending/:workorder_id', to: 'operator_views#to_pending', as: :to_pending
          get 'new_production/:workorder_id', to: 'operator_views#new_production', as: :new_production
          put 'add_production', to: 'operator_views#add_production', as: :add_production
          get 'new_global_production', to: 'operator_views#new_global_production', as: :new_global_production
          put 'add_global_production', to: 'operator_views#add_global_production', as: :add_global_production
          get 'edit_open_production/:production_id', to: 'operator_views#edit_open_production', as: :edit_open_production
          get 'edit_open_downtime/:downtime_id', to: 'operator_views#edit_open_downtime', as: :edit_open_downtime
          patch 'update_open_production/:production_id', to: 'operator_views#update_open_production', as: :update_open_production
          patch 'update_open_downtime/:downtime_id', to: 'operator_views#update_open_downtime', as: :update_open_downtime
          get 'edit_production/:production_id', to: 'operator_views#edit_production', as: :edit_production
          patch 'update_production/:production_id', to: 'operator_views#update_production', as: :update_production
          post 'create_quality', to: 'operator_views#create_quality'
          get 'quality_check_report/:quality_defect_id', to: 'operator_views#quality_check_report', as: :quality_check_report
          patch 'add_packaging', to: 'operator_views#add_packaging', as: :add_packaging
          put 'create_production_increment', to: 'operator_views#create_production_increment', as: :create_production_increment
          put 'close_production_increment/:production_id', to: 'operator_views#close_production_increment', as: :close_production_increment
          put 'update_production_increment/:production_id', to: 'operator_views#update_production_increment', as: :update_production_increment
          put 'update_production_decriment/:production_id', to: 'operator_views#update_production_decriment', as: :update_production_decriment
          get 'new_production_increment/:workorder_id', to: 'operator_views#new_production_increment', as: :new_production_increment
          get 'downtimes_counter_form', to: 'operator_views#downtimes_form', as: :downtimes_form
          put 'submit_downtime_timer_form'
        end
      end

      resources :downtimes do
        member do
          get 'history_downtimes'
        end
      end

      get 'machines/:id/deleted_downtimes', to: 'downtimes#deleted_downtimes', as: :deleted_downtimes
      get 'machines/deleted_downtime/:id', to: 'downtimes#deleted_downtime', as: :deleted_downtime
      get 'new_global', to: 'downtimes#new_global'
      post 'add_global_downtime', to: 'downtimes#create_global'
      get 'machines/:machine_id/new_downtime', to: 'downtimes#new_downtime_workorder', as: :new_downtime_workorder

      resources :productions_import, only: %i[new create]
      resources :productions do
        member do
          get 'history_production'
          get 'generate_production_pdf', to: 'productions#generate_pdf'
          get 'generate_production_excel', to: 'productions#generate_excel'
          get 'quality_check_report/:quality_defect_id', to: 'productions#quality_check_report', as: :quality_check_report
          get 'form_control_agent', to: 'productions#form_control_agent', as: :form_control_agent
          get 'form_production_report_validation'
          match 'create_form_control_agent', to: 'productions#create_form_control_agent', via: %i[post patch]
          match 'create_form_production_report_validation', to: 'productions#create_form_production_report_validation', via: %i[post patch]
          get 'edit_quality_check_report/:quality_defect_id', to: 'productions#edit_quality_check_report', as: :edit_quality_check_report
          get 'add_quality_control_production', to: 'productions#add_quality_control_production', as: :add_quality_control_production
          post 'create_quality_control_production', to: 'productions#create_quality_control_production', as: :create_quality_control_production
          post :update_quality_check
          get :traceability
        end

        collection do
          get :generate_list_pdf
          get 'new_production_product/:product_id', to: 'productions#new_production_product'
          get 'deleted_productions', to: 'productions#deleted_productions', as: 'deleted_items'
          get 'deleted_production', to: 'productions#deleted_production', as: 'deleted_item'
        end
      end

      resources :workorders, as: 'manufacturing_workorders' do
        member do
          patch 'duplicate'
          patch 'close_workorder'
          get 'add_batches'
        end

        member do
          get 'workorder_list_action', to: 'workorders#workorder_list_action'
          get 'new_production_modal', format: :js
          get 'schedule_workorder'
          get 'history_workorder'
          post 'auto_generate_subworkorders'
          patch 'add_packaging/:packaging_id', to: 'workorders#add_packaging', as: :add_packaging
          patch 'production_operator_scanner'
          get 'production_operator_scanner'
          delete 'production_operator_scanner'
          get 'workorder_iteration'
          patch 'assign_next_iteration'
          patch 'assign_previous_iteration'
        end

        collection do
          get 'edit_open_production/:production_id', to: 'workorders#edit_open_production', as: :edit_open_production
          get 'edit_open_downtime/:downtime_id', to: 'workorders#edit_open_downtime', as: :edit_open_downtime
          get 'edit_open_downtime_issue/:downtime_id/:downtime_category_id', to: 'workorders#edit_open_downtime_issue', as: :edit_open_downtime_issue
          patch 'update_open_production/:production_id', to: 'workorders#update_open_production', as: :update_open_production
          patch 'update_open_downtime/:downtime_id', to: 'workorders#update_open_downtime', as: :update_open_downtime
          patch 'update_open_downtime_issue/:downtime_id/:downtime_category_id', to: 'workorders#update_open_downtime_issue', as: :update_open_downtime_issue
          get 'edit_production/:production_id', to: 'workorders#edit_production', as: :edit_production
          patch 'update_production/:production_id', to: 'workorders#update_production', as: :update_production
          get 'deleted_workorders', to: 'workorders#deleted_workorders', as: :deleted_items
          get 'deleted_workorder', to: 'workorders#deleted_workorder', as: :deleted_item
          get 'new_internal'
          post 'create_internal_order'
        end
        collection do
          get :export_pdf
          get :export_xlsx
        end
      end

      resources :aps, as: 'aps', only: [:update] do
        collection do
          get 'board'
          get 'mrp'
          get :export_xlsx
          get :export_pdf
        end
        member do
          put 'set_workorder_to_waiting'
          get 'machine_lane'
        end
      end

      get 'workorders', to: 'workorders#index', as: :workorders

      get 'production/board/machine/:id', to: 'workorders#machine', as: :machine_production_board
      get 'production/board', to: 'workorders#production_board'
      get 'production_details/board', to: 'aps#production_board_details'
      put 'add_production', to: 'workorders#add_production'
      put 'set_workorder_to_waiting/:id', to: 'workorders#set_workorder_to_waiting', as: 'set_workorder_to_waiting'
      get 'workorder_components', to: 'workorders#workorder_components', format: :js
      get 'iterations/:id/check_previous_allocations', to: 'iterations#check_previous_allocations', as: :check_previous_allocations
      get 'workorders/:id/iterations', to: 'workorders#iterations', as: :workorder_iterations
    end

    namespace :stock do
      get 'find_by_code', to: 'stock_pickings#find_by_code'
      get 'find_batch_by_number', to: 'stock_pickings#find_batch_by_number'
      get 'available_batch_quantity_and_warehouse_id', to: 'stock_pickings#available_batch_quantity_and_warehouse_id'
      get 'smart_scan', to: 'stock_pickings#smart_scan'
      post 'stock_pickings/transactions', to: 'stock_pickings#create_transaction'
      resources :stock_pickings do
        collection do
          post 'create_automatic'
          post 'create_automatic_from_workorder'
          post 'create_automatic_from_production'
          post 'create_automatic_from_deliverynote'
          post 'create_transaction_from_scan'
          get 'stock_pickings/overview', to: 'stock_pickings#overview', as: :stock_pickings_overview
          get 'stock_pickings/new_transaction', to: 'stock_pickings#new_transaction'
          post 'stock/stock_pickings/:id/close', to: 'stock_pickings#close_stockpicking', as: :close_stockpicking
        end
      end
    end
    # API

    namespace :api do
      namespace :v1 do
        get 'ping', to: 'base#ping'
        post 'register_make_webhook', to: 'base#register_make_webhook'
        post 'swiver', to: 'swiver#receive'
        resources :consumed_articles
        resources :productions
        resources :products do
          resources :boms
          resources :operations_machines
        end
        resources :customers
        resources :downtimes
        resources :transactions
        resources :warehouses do
          resources :transactions, only: [:show]
          patch :update_warehouses_product_quantity, on: :collection
          put :update_warehouses_product_quantity, on: :collection # for Sage integration, it uses PUT instead of PATCH
        end
        resources :orders do
          resources :workorders
        end
        resources :machines do
          put :increment_production, on: :member
        end
        resources :sensors
        resources :workorders do
          member do
            post 'close_workorder'
          end
        end
        patch 'warehouses/:warehouse_id/update_product_quantity/:id', to: 'warehouses#update_product_quantity', as: :update_product_quantity_warehouse
        resources :suppliers
        resources :operators do
          post :create_operators, on: :collection
        end
        # OT endpoints
        post 'ot/counter', to: 'otcount#create', as: :create_ot_counter_points
        post 'ot/sensor', to: 'otsensor#create', as: :create_ot_sensor_points
        post 'ot/flow', to: 'otflow#create', as: :create_ot_flow_points
        get 'ot/counter', to: 'otcount#create'
        get 'ot/sensor', to: 'otsensor#create'
        post 'ot/energy', to: 'otenergy#create', as: :create_ot_energy_points
      end
    end
  end
end
