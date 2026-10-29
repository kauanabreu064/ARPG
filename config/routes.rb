Rails.application.routes.draw do
  resources :campaigns, only: [ :index, :show, :new, :create ] do
    patch :start, on: :member
    resource :initial_equipment_rules, only: [ :edit, :update ]
    patch "character_sheets/:membership_id/approve_advanced_stage", to: "characteristic_approvals#update", as: :approve_advanced_stage
    resource :collective_purpose_selection, only: [ :edit, :update ] do
      patch :replace
    end
    resource :collective_purposes, only: [ :edit, :update ]

    resources :campaign_invitations, only: [ :create ]

    resource :character_sheet_resources, only: [ :edit, :update ]

    resource :character_sheet,
             only: [ :show, :new, :create, :edit, :update ]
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

  get "up" => "rails/health#show", as: :rails_health_check
end
