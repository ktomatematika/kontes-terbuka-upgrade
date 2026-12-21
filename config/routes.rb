Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check
  if Rails.env.development? || Rails.env.test?
    get "maintenance" => "application#maintenance", as: :maintenance
  end
end
