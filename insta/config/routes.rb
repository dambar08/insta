# frozen_string_literal: true

Rails.application.routes.draw do
  devise_for :admins
  devise_for :users, controllers: { registrations: "users/registrations" }
  use_doorkeeper
  if Rails.env.development?
    mount GraphiQL::Rails::Engine, at: "/graphiql", graphql_path: "/graphql"
    mount LetterOpenerWeb::Engine, at: "/letter_opener"
    mount Rswag::Api::Engine => "/api-docs"
    mount Rswag::Ui::Engine => "/api-docs"
    mount Blazer::Engine, at: "/blazer"
  end
  if Rails.env.test?
  end
  if Rails.env.production?
  end
  post "/graphql", to: "graphql#execute"

  get "manifest" => "pwa#manifest", as: :pwa_manifest, defaults: { format: :json }
  get "service-worker" => "pwa#service_worker", as: :pwa_service_worker, defaults: { format: :js }
  resources :issues, only: [:new, :create, :show]
  namespace :users do
    resources :comments
    resources :notifications
  end
  root "pages#index"
  resources :pages, path: "", only: [] do
    collection do
      get :about
      get :tos
      get :cookies
      get :privacy
      get :accessibility
    end
  end

  resources :notifications
  resources :user_blocks

  # ADMINS START
  namespace :admins do
    resources :verification_requests
    root "home#show", as: :admin_root
    resources :users
    resources :reports
    resources :settings
    resources :verification_requests, only: [:index, :show] do
      member do
        patch :review
        patch :approve
        patch :reject
      end
    end
  end
  # ADMINS END

  namespace :users, path: :app do
    root "home#show", as: :app_root
    resources :posts, only: [:new, :create, :edit, :update, :destroy]
    resource :explore, only: [:show] do
      collection do
        get "tabs/for_you", to: "explore#show"
        get "tabs/trending", to: "explore#trending"
      end
    end
    resources :verification_requests, only: [:index, :show, :create]
    resources :reels, only: [:index, :show]
    post "posts/:id/like", to: "posts#like", as: :like_post
    delete "posts/:id/like", to: "posts#unlike", as: :unlike_post
    post "posts/:post_id/comments", to: "post_comments#create", as: :post_comments
    post "posts/:post_id/comments/:comment_id/replies", to: "post_comments#reply", as: :post_comment_replies
    delete "comments/:id", to: "post_comments#destroy", as: :post_comment
    resources :bookmarks, only: [:index, :create, :destroy]
    resources :settings do
    end
    patch "settings", to: "settings#update", as: :update_settings
    post "@:username/follow", to: "relationships#follow", as: :follow_account
    delete "@:username/follow", to: "relationships#unfollow", as: :unfollow_account
    delete "follow_requests/:id/cancel", to: "relationships#cancel_follow_request", as: :cancel_follow_request
    patch "follow_requests/:id/accept", to: "relationships#accept_follow_request", as: :accept_follow_request
    delete "follow_requests/:id", to: "relationships#reject_follow_request", as: :reject_follow_request
    get "follow_requests", to: "relationships#follow_requests", as: :follow_requests
    post "@:username/block", to: "relationships#block", as: :block_account
    delete "@:username/block", to: "relationships#unblock", as: :unblock_account
    post "@:username/mute", to: "relationships#mute", as: :mute_account
    delete "@:username/mute", to: "relationships#unmute", as: :unmute_account
    post "@:username/close-friends", to: "relationships#add_close_friend", as: :add_close_friend
    delete "@:username/close-friends", to: "relationships#remove_close_friend", as: :remove_close_friend
    resource :account do
      collection do
        get :followers
        get :followings
        get :blocked_accounts
        get :close_friends
        get :export
        get :deletion_pending
        delete :request_deletion
        patch :cancel_deletion
      end
    end
    resources :notifications, only: [:index, :show] do
      collection do
        get :mentions
        get :verified
      end
    end
    get "@:username", to: "accounts#show"
  end
  resources :users, except: [:show] do
    collection do
      get "followers"
      get "followings"
    end
  end
  get "up" => "rails/health#show", as: :rails_health_check

  get "@:username", to: "profiles#show"
  draw(:api)

  unless Rails.env.production?
    get "/rails/mailers", to: "rails/mailers#index"
    get "/rails/mailers/*path", to: "rails/mailers#preview"
  end
end
