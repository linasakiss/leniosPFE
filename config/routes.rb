Rails.application.routes.draw do
    devise_for :users, controllers: {
        sessions: 'users/sessions',
        registrations: 'users/registrations'
      }

    scope module: :backend do
      resources :warehouses do
        resources :transactions, only: [:index, :new, :create, :show]
      end

      resources :products do
          resources :prices
          member do
              get 'price_history'
          end
      end

      resources :associations
    end

    root 'backend/pages#index'
end
