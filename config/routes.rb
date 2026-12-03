Rails.application.routes.draw do
  namespace :api do
    resources :tasks, only: %i[index show create update destroy]
    resources :bulk_tasks, only: :create
    resource :assistant, only: :create
    resources :task_drafts, only: :create
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
