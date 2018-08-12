Rails.application.routes.draw do
  devise_for :users, skip: [:registrations], controllers: {
    sessions: 'users/sessions'
  }

  constraints(Constraints::SubdomainNotRequired) do
    devise_for :users, only: [:registrations], controllers: {
      registrations: 'users/registrations'
    }

    root 'frontend/pages#index'
    get 'inscription', to: 'frontend/signups#new'
    resources :draft_companies, only: [:create]
  end

  constraints(Constraints::SubdomainRequired) do
    root 'backend/pages#index'

    scope module: :backend do
      resources :companies, only: %i[show edit update]
      resources :users
      resources :warehouses do
        member do
          post 'create_warehouse_product', to: 'products#create_warehouse_product', as: 'create_product'
        end
        resources :transactions, only: %i[index new create show] do
          collection do
            get 'new_in_place'
          end
        end
      end



      resources :products do
        resources :prices
        member do
          get 'price_history'
        end
      end

      resources :associations, except: %i[index show edit update]
    end

    scope module: :manufacturing do
      resources :machines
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
