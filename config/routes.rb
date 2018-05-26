Rails.application.routes.draw do
  scope module: :backend do
    resources :products
  end
  # For details on the DSL available within this file, see http://guides.rubyonrails.org/routing.html

    root 'backend/pages#index'
end
