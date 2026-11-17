Rails.application.routes.draw do
  get "campaign_updates", to: "campaign_updates#index", as: :directory_campaign_updates

  resources :campaigns, only: [ :index, :show, :new, :create, :destroy ] do
    get "character_sheets/:membership_id/portrait", to: "character_portraits#show", as: :character_portrait
    patch "character_sheets/:membership_id/portrait", to: "character_portraits#update"
    delete "character_sheets/:membership_id/portrait", to: "character_portraits#destroy"
    patch "character_sheets/:membership_id/aptitudes", to: "character_aptitudes#update", as: :character_aptitudes
    get "updates", to: "campaign_updates#show", as: :updates
    get "master_screen", to: "master_screens#show", as: :master_screen
    patch :start, on: :member
    patch :authorize_collective_preparation, on: :member
    patch "character_sheets/:membership_id/resources", to: "campaign_character_sheet_resources#update", as: :player_character_sheet_resources
    get "character_sheets/:membership_id", to: "campaign_character_sheets#show", as: :player_character_sheet
    get "character_sheets/:membership_id/inventory", to: "character_inventories#show", as: :character_inventory
    patch "character_sheets/:membership_id/inventory", to: "character_inventories#update"
    get "late_arrivals/:membership_id/setup", to: "late_arrival_setups#edit", as: :edit_late_arrival_setup
    patch "late_arrivals/:membership_id/setup", to: "late_arrival_setups#update", as: :late_arrival_setup
    resources :purpose_cycles, only: [ :index, :create, :show, :update ] do
      get :history, on: :collection
      patch :fulfill, on: :collection
    end
    resources :assimilation_events, only: [ :index, :create, :show, :update ] do
      post :buy, on: :member
    end
    resource :camp, only: [ :show, :update ] do
      get :history
      resources :npcs, controller: "camp_npcs", only: [ :create, :update ] do
        resources :requests, controller: "camp_npc_requests", only: [ :create, :update ]
      end
    end
    resources :equipment_proposals, only: [ :index, :new, :create, :show ] do
      patch :review, on: :member
    end
    resources :shop_purchases, only: [ :create ] do
      patch :refund, on: :member
    end
    resources :shop_characteristic_requests, only: [ :index, :create, :show ] do
      patch :review, on: :member
    end
    resources :experience_adjustments, only: [ :index, :new, :create, :show ]
    resources :character_sheet_restoration_requests, only: [ :index, :show, :create ] do
      patch :review, on: :member
    end
    get "character_sheets/:membership_id/history", to: "character_sheet_histories#index", as: :character_sheet_history
    get "character_sheets/:membership_id/history/:id", to: "character_sheet_histories#show", as: :character_sheet_history_entry
    resource :initial_equipment_rules, only: [ :edit, :update ]
    patch "character_sheets/:membership_id/approve_advanced_stage", to: "characteristic_approvals#update", as: :approve_advanced_stage
    resource :collective_purpose_selection, only: [ :edit, :update ] do
      patch :replace
    end
    resource :collective_purposes, only: [ :edit, :update ]

    resources :campaign_invitations, only: [ :create ]

    resource :character_sheet_resources, only: [ :edit, :update ] do
      get :preview
    end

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
  resource :registration, only: [ :new, :create ]
  resource :password_change, path: "account/password", only: [ :edit, :update ]
  resource :session
  resources :passwords, param: :token

  get "up" => "rails/health#show", as: :rails_health_check
end
