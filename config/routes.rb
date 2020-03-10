Rails.application.routes.draw do
  devise_for :adminusers, skip: [:registrations]
  devise_for :users, skip: [:registrations], controllers: {
    sessions: 'users/sessions'
  }

  constraints(Constraints::SubdomainNotRequired) do
    devise_for :users, only: [:registrations], controllers: {
      registrations: 'users/registrations'
    }

    root 'frontend/pages#index'

    scope module: :frontend do
      get 'who_are_we', to: 'pages#who_are_we'
      resources :partner_requests, only: [:new, :create]
    end
  end

  namespace :admin do
    get 'dashboard', to: 'pages#index'
    get '/', to: 'pages#index'
    resources :company_types
    resources :subscription_types
    resources :subscriptions
    resources :companies do
      resources :users
    end
    resources :partner_requests, only: [:index, :update]
  end

  constraints(Constraints::SubdomainRequired) do
    root 'backend/pages#index'

    scope module: :backend do
      resources :companies, only: %i[show edit update] do
        member do
          patch 'update_logo', constraints: {format: :js}
        end       
      end
      resources :delivery_notes

      resources :users do
        member do
          patch 'update_avatar', constraints: {format: :js}
        end
      end

      resources :warehouses do
        member do
          post 'create_warehouse_product', to: 'products#create_warehouse_product', as: 'create_product'
        end
        resources :transactions, only: %i[index new create show edit update] do
          collection do
            get 'new_in_place', format: :js
          end
        end
      end

      resources :products do
        member do
          patch 'update_picture', constraints: {format: :js}
        end
        resources :prices
        member do
          get 'prices/buy/new', to: 'prices#new_buy'
          get 'price_history'
          delete 'destroy_characteristic'
        end
      end

      resources :associations, except: %i[index show edit update]

      get 'generate_pdf', to: 'delivery_notes#generate_pdf'
    end

    # Stock : Module
    scope module: :stock do
      resources :products, as: 'products_navigator', path: 'articles', only: [:show] do
        collection do
          get 'overview'
        end
      end

      resources :warehouses, only: [:show] do
        resources :inventories, except: %i[index edit update] do
          resources :inventory_items, only: %i[new create destroy]
          member do
            put 'confirm'
          end
        end
      end
    end

    namespace :stock do
      get 'warehouses/overview', to: 'warehouses#overview'
    end

    # Ordering : Orders Management
    scope module: :ordering do
      resources :customers
      resources :orders do
        member do
          put 'set_to_production'
          put 'set_to_pending'
          put 'set_to_stocked'
          put 'set_to_delivered'
          put 'set_to_archived'
        end
        collection do
          get 'board'
          get 'new_internal'
        end
      end
    end

    # Manufacturing :  Manufacturing Mangement
    scope module: :manufacturing do
      resources :machines

      resources :productions

      resources :workorders, as: 'manufacturing_workorders' do
        member do
          patch 'duplicate'
        end
      end

      get 'production/board', to: 'workorders#production_board'
      put 'add_production', to: 'workorders#add_production'
      put 'set_workorder_to_waiting/:id', to: 'workorders#set_workorder_to_waiting', as: 'set_workorder_to_waiting'
      get 'workorder_components', to: 'workorders#workorder_components', format: :js
    end

    # Bepack specific routes (out of project scope)
    namespace :bepack do
      get 'dashboard', to: 'pages#dashboard'

      get 'trello', to: 'pages#trello'

      # Swiver Module
      get 'swiver', to: 'swiver#index'
      get 'swiver_add_invoice', to: 'swiver#new_invoice'
      get 'swiver_new_delivery', to: 'swiver#new_delivery'
      post 'create_transaction',  to: 'swiver#create_transaction'
      post 'update_transactions', to: 'swiver#update_transactions'
    end
    ### end###
  end
end
