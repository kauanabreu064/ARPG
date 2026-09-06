Rails.application.routes.draw do
  resources :campaigns, only: [ :index, :show, :new, :create ] do
    resources :campaign_invitations, only: [ :create ]

  resource :character_sheet,
            only: [ :new, :create, :edit, :update ] do
      patch :complete
    end
  end
  resources :campaign_invitations, only: [ :show ] do
    member do
      post :accept
    end
  end
  root "home#index"
  get "home/index"
  resource :session
  resources :passwords, param: :token
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
end
