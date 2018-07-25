Rails.application.routes.draw do
  devise_for :users, controllers: {
    sessions: 'users/sessions',
    registrations: 'users/registrations'
  }

  constraints(Constraints::SubdomainRequired) do
    root 'backend/pages#index'
    scope module: :backend do
      resources :companies, only: %i[show edit]
      resources :warehouses do
        resources :transactions, only: %i[index new create show]
      end

      resources :products do
        resources :prices
        member do
          get 'price_history'
        end
      end

      resources :associations, except: %i[index show edit update]
    end
  end
end
