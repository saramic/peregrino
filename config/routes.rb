Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html
  if Rails.env.local?
    # a test only route used by spec/features/it_works_spec.rb
    get "test_root", to: "rails/welcome#index", as: "test_root_rails"
  end

  if Rails.env.development?
    mount Lookbook::Engine, at: "/rails/lookbook"
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  root "journey#start"
  get "journey/locate",   to: "journey#locate"
  get "journey/locality", to: "journey#locality"
  get "journey/narrate",  to: "journey#narrate"
  get "journey/spot",     to: "journey#spot"
  post "journey/spot/narrate", to: "journey#narrate_spot"

  # Page-tab navigation shown once a journey has started, sharing the same
  # header as the landing page above.
  get "journey/overview",     to: "journey#overview"
  get "journey/call_history", to: "journey#call_history"
  get "journey/queue",        to: "journey#queue"
end
