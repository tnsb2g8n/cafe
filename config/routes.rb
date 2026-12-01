Rails.application.routes.draw do
  resources :tasks, except: :show
  resources :bulk_tasks, only: %i[new create]
  resource :assistant, only: %i[show create]

  get "up" => "rails/health#show", as: :rails_health_check

  root "tasks#index"
end
