Rails.application.routes.draw do
  root "static_pages#top"
  get "terms", to: "static_pages#terms", as: :terms
  get "privacy_policy", to: "static_pages#privacy_policy", as: :privacy_policy
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  resources :users, only: %i[new create]
  resource :account_settings, only: [ :show ]
  resource :user_name, only: [ :edit, :update ]
  get "login", to: "sessions#new"
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy"
  get "calendar", to: "calendars#index", as: :calendar
  get "holding_period_profit_losses", to: "holding_period_profit_losses#index", as: :holding_period_profit_losses
  get "calendar/daily_profit_losses", to: "calendars#daily_profit_losses", as: :calendar_daily_profit_losses
  get "calendar/daily_profit_losses/:date", to: "calendars#show", as: :calendar_daily_profit_loss
  get "calendar/position_holding_periods", to: "calendars#position_holding_periods", as: :calendar_position_holding_periods
  resources :positions, only: [ :index, :new, :create, :show, :edit, :update, :destroy ] do
    member do
      get :confirm_delete
    end

    resources :settlements, only: [ :new, :create, :edit, :update, :destroy ]
  end
  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
