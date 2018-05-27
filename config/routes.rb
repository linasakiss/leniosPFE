Rails.application.routes.draw do
    scope module: :backend do
        resources :products
        resources :associations
    end

    root 'backend/pages#index'
end
