Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token

  root "dashboard#show"

  get "office", to: "dashboard#office", as: :office_dashboard
  get "technician", to: "dashboard#technician", as: :technician_dashboard
  get "owner", to: "dashboard#owner", as: :owner_dashboard

  resources :customers, except: :destroy
  resources :jobs, except: :destroy

  get "up" => "rails/health#show", as: :rails_health_check
end
