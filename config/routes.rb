Rails.application.routes.draw do
  devise_for :users

  resources :ingredients do
    member { patch :restore }
  end
  resources :measures, only: %i[index show new create edit update]
  resources :dishes do
    member { patch :restore }
  end
  resources :combos do
    member { patch :restore }
  end
  resources :sale_price_histories, only: %i[new create]

  resources :orders, only: %i[index show new create]
  resources :customers, only: %i[index show new create edit update destroy] do
    member { patch :restore }
  end
  resources :purchases, only: %i[index show new create] do
    member { patch :annul }
  end
  resources :wastes, only: %i[index show new create]
  resources :users, only: %i[index show new create edit update]
  resources :roles, only: %i[index show new create edit update]
  resources :settings, only: %i[index edit update]
  resources :suppliers do
    member { patch :restore }
  end

  get "kds", to: "kds#index", as: :kds

  root "dashboard#index"
end