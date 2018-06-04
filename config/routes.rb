Rails.application.routes.draw do
    scope module: :backend do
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
