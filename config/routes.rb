Rails.application.routes.draw do
  namespace :api do
    resources :suggestions, only: :create
    resources :dishes, only: %i[index show create update destroy]
    resources :meals, only: %i[index create destroy]
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
