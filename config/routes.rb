Rails.application.routes.draw do
  # WebSockets (Action Cable) para el KDS en vivo.
  mount ActionCable.server => "/cable"

  # El registro público está deshabilitado: las cuentas las crea un
  # administrador/gerente desde UsersController (POST /users).
  devise_for :users, skip: [ :registrations ]

  resources :ingredients do
    member { patch :restore }
  end
  resources :measures, only: %i[index show]
  resources :dishes do
    member do
      patch :restore
      post :add_images
      delete :remove_image
    end
  end
  resources :combos do
    member do
      patch :restore
      post :add_images
      delete :remove_image
    end
  end
  resources :sale_price_histories, only: %i[new create]

  resources :orders, only: %i[index show new create] do
    member do
      patch :cancel
      patch :serve_all
      patch :update_tip
    end

  resource :invoice, only: :show do
    member { get :ticket }
  end

    resources :order_details, only: %i[create destroy] do
      collection do
        post :create_batch
      end
      member do
        patch :start_preparation
        patch :ready
        patch :serve
        patch :cancel
      end
    end

    resources :payments, only: %i[new create]
  end
  resources :customers, only: %i[index show new create edit update destroy] do
    collection do
      get :search
    end
    member { patch :restore }
  end
  resources :purchases, only: %i[index show new create] do
    member { patch :annul }
  end
  resources :stock_movements, only: %i[index]
  resources :stock_adjustments, only: %i[new create]
  resources :wastes, only: %i[index show new create] do
    member do
      patch :approve
      patch :reject
    end
  end
  resources :users,
            constraints: { id: /[0-9a-f-]{36}/i } do
    member do
      patch :restore
    end
  end
  resources :roles, only: %i[index show]
  resource :settings, only: %i[edit update]
  resources :suppliers do
    collection do
      get :search
    end
    member { patch :restore }
  end

  resources :reports, only: :index do
    collection do
      get :cash_closing
      get :monthly_sales
      get :top_employees
    end
  end

  get "kds", to: "kds#index", as: :kds
  get "kds/board", to: "kds#board", as: :kds_board

  get "dashboard", to: "dashboard#index", as: :dashboard

  root "landing#index"
end
