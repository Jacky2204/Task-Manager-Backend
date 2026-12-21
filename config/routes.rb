Rails.application.routes.draw do
  namespace :api do
    post "register", to: "auth#register"
    post "login", to: "auth#login"
    post "logout", to: "auth#logout"

    # delete user if current user is admin
    delete "user/:id", to: "auth#destroy"
    # all users with pagination
    get "users", to: "auth#index"
    patch "user/:id", to: "auth#update"

    # all users without pagination
    get "user", to: "auth#user_dashboard"

    # create admin
    post "admin", to:"auth#create_admin"
    
    # Task CRUD routes
    resources :tasks, only: [
      :index,
      :show,
      :create,
      :update,
      :destroy
    ]

    get "task", to:"tasks#task_dashboard"
  end
end
