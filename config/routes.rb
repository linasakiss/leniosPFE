Rails.application.routes.draw do
    devise_for :users, controllers: {
        sessions: 'users/sessions',
        registrations: 'users/registrations'
      }

    scope module: :backend do
      resources :warehouses
      resources :transactions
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
