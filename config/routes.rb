Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token

  root "dashboard#show"

  get "office", to: "dashboard#office", as: :office_dashboard
  get "technician", to: "dashboard#technician", as: :technician_dashboard
  get "owner", to: "dashboard#owner", as: :owner_dashboard

  get "schedule", to: "schedules#show", as: :schedule

  resources :customers, except: :destroy

  resources :jobs, except: :destroy do
    get :availability, on: :collection

    resource :status, only: :update, module: :jobs
  end

  # Public page behind a signed link that office staff share with a customer.
  # The token may be followed by stray punctuation when a link is pasted from
  # a sentence, so anything up to the next slash is accepted and the
  # controller decides whether it is valid.
  get "track/:token", to: "tracking#show", as: :tracking,
    format: false, constraints: { token: /[^\/]+/ }

  get "up" => "rails/health#show", as: :rails_health_check
end
