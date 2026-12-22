# frozen_string_literal: true

# KTOM REVIEW 2.4.1 | Keep the original entry points
Rails.application.routes.draw do
  get 'up' => 'rails/health#show', as: :rails_health_check
  next unless Rails.env.development? || Rails.env.test?

  get 'maintenance' => 'application#maintenance', as: :maintenance
  # KTOM REVIEW 2.4.2 | Map accounts, roles and public pages
  root 'welcome#index'
  # Comment root and uncomment these to enter maintenance mode:
  # root 'application#maintenance'
  # match '*path', to: 'application#maintenance', via: :all

  resources :users, only: %i[index new create show edit update destroy], constraints: { id: /\d+(?:-[a-zA-Z0-9]+)?/ } do
    member do
      get 'change-password', to: 'users#change_password'
      post 'change-password', to: 'users#process_change_password'
      patch 'referrer-update', to: 'users#referrer_update'
      put 'referrer-update', to: 'users#referrer_update'
    end

    collection do
      get 'sign', to: 'welcome#sign'
      get 'register', to: 'users#new'
      get 'login', to: 'sessions#new'
      post 'login', to: 'sessions#create'
      delete 'logout', to: 'sessions#destroy'
      post 'forgot', to: 'users#process_forgot_password'

      post 'check', to: 'users#check_unique'
      get 'verify/:verification', to: 'users#verify', as: 'verify'
      get 'reset-password/:verification', to: 'users#reset_password',
                                          as: 'reset_password'
      post 'reset-password/:verification', to: 'users#process_reset_password'
    end

    resources :user_notifications, path: '/user-notifications',
                                   only: %i[index create] do
      collection do
        delete 'delete', to: 'user_notifications#delete'
        get '/unsubscribe_from_all_notifications/:token', to: 'user_notifications#unsubscribe_from_all_notifications',
                                                          as: :unsubscribe_from_all_notifications
        get '/unsubscribe_from_one_notification/:token/', to: 'user_notifications#unsubscribe_from_one_notification',
                                                          as: :unsubscribe_from_one_notification
      end
    end

    resource :about_user, path: 'about-user', only: %i[create edit update destroy] do
      get :image
    end
  end

  resources :roles, only: %i[create destroy] do
    collection do
      get '', to: 'roles#manage', as: ''
    end
  end

  # KTOM REVIEW 2.4.3 | Route contest resources
  resources :contests, except: [:edit] do
    member do
      get 'admin', to: 'contests#admin'
      get 'summary', to: 'contests#summary'
      post 'read-problems', to: 'contests#read_problems'
      get 'results', to: 'contests#download_results',
                     defaults: { format: 'pdf' }
      get 'problem-pdf', to: 'contests#download_problem_pdf'
      get 'marker', to: 'roles#assign_markers'
      get 'ms-pdf', to: 'contests#download_marking_scheme'
      get 'reports', to: 'contests#download_reports'
      post 'refresh', to: 'contests#refresh'
      post 'send_certificates', to: 'contests#send_certificates'
    end

    resources :user_contests, path: 'user-contests', only: %i[new create]
    get 'user-contests/download-certificates-data', to: 'user_contests#download_certificates_data', as: :certificate_data

    delete 'short-problems', to: 'short_problems#destroy_on_contest', as: :clear_short
    delete 'long-problems', to: 'long_problems#destroy_on_contest', as: :clear_long
    resources :short_problems, path: 'short-problems', shallow: true, only: %i[create edit update destroy]
    post 'short-submissions', to: 'short_submissions#create_on_contest', as: :short_submissions
    resources :long_problems, path: 'long-problems', shallow: true, only: %i[create edit update destroy] do
      member do
        get 'submissions', to: 'long_problems#download_submissions'
        post 'upload-report', to: 'long_problems#upload_report'
        post 'marker', to: 'roles#create_marker'
        delete 'marker', to: 'roles#remove_marker'
        match 'autofill', via: %i[patch put]
      end
      get 'temporary-markings', to: 'temporary_markings#new_on_long_problem', as: :temporary_markings
      post 'temporary-markings', to: 'temporary_markings#modify_on_long_problem'
      get 'long-submissions', to: 'long_submissions#mark'
      match 'long-submissions', to: 'long_submissions#submit_mark', via: %i[patch put]
      resources :long_submissions, path: 'long-submissions', only: %i[create destroy] do
        get '', to: 'long_submissions#download', on: :member, as: ''
      end
    end

    resources :feedback_questions, path: 'feedback-questions', except: %i[index new show] do
      post :copy, on: :collection, action: :copy_across_contests
      delete '', on: :collection, action: :destroy_on_contest
    end
    resources :feedback_answers, path: 'feedback-answers', only: [] do
      get 'new', on: :collection, as: :new, action: :new_on_contest
    end
    get 'feedback-answers', to: 'feedback_answers#download_on_contest', as: :feedback_answers
    post 'feedback-answers', to: 'feedback_answers#create_on_contest'
  end

  # KTOM REVIEW 2.4.2 | Map accounts, roles and public pages
  delete 'referrers/reset', to: 'referrers#reset', as: :reset_referrers

  %w[home rumah utama].each { |r| get "/#{r}", to: 'home#index' }
  %w[faq faqs pertanyaan].each { |r| get "/#{r}", to: 'home#faq' }
  %w[book books buku].each { |r| get "/#{r}", to: 'home#book' }
  %w[donate donasi sumbang].each { |r| get "/#{r}", to: 'home#donate' }
  get '/about/:id/portrait', to: 'home#portrait', as: :portrait
  %w[about tentang].each { |r| get "/#{r}", to: 'home#about' }
  %w[privacy privasi].each { |r| get "/#{r}", to: 'home#privacy' }
  %w[terms syarat ketentuan].each { |r| get "/#{r}", to: 'home#terms' }
  %w[contact kontak hubungi].each { |r| get "/#{r}", to: 'home#contact' }

  get '/penguasa', to: 'home#admin', as: :admin
  post '/masq', to: 'home#masq'
  delete '/masq', to: 'home#unmasq'
  resources :long_submissions, only: :new
end
