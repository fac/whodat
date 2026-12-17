Rails.application.routes.draw do
  resource :login, only: [:new, :destroy]
  get "login/create", to: "logins#create", as: :create_login

  get "/who", to: "who#play", as: :play
  get "/avatars/:id", to: "avatars#show", as: :avatar

  root "who#index"
end
