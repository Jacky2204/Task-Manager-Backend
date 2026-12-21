# module Api
class Api::AuthController < ApplicationController

  # Registration and login do not require authentication
    skip_before_action :authenticate_user!, only: [:register, :login]

  # path:POST /api/register
  def register
    # create new user object
    user=User.new(user_params)

    # Public registration always creates a normal user.
    user.role=:user

    # save user and show message, store data and display status in json form.
    # also display error if occured.
    if user.save
      return render json: {
        message:"Registered Successfully",
        user:{
          id: user.id,
          name:user.name,
          email:user.email,
          role:user.role
          # can't add password because this data goes to frontend
        }
      },status: :created # HTTP status code 201
      else
        return render json: {
          error:user.errors.full_messages
        },status: :unprocessable_entity # HTTP status code 422
      
    end
  end

  # path:POST /api/login
  def login
    # find user using email comes from user.
    user=User.find_by(email: params[:email])

    # check user and match both password
    if user&.authenticate(params[:password])
      # create JWT Token
      token=JWT.encode(
        {
          user_id:user.id,
          # add expiry time for 24 hours from now
          exp:24.hours.from_now.to_i
        },
        Rails.application.secret_key_base,
        "HS256"
      )

      # display and send data, message, token in json format
      return render json: {
        message:"Login Successfully",
        token:token,
        user:{
          id: user.id,
          name:user.name,
          email:user.email,
          role:user.role
        }
      }, status: :ok # 200
      else 
        return render json: {
          error: "Invalid email or password"
        }, status: :unauthorized # 401
      end
  end

  # path:POST /api/logout
  def logout
    return render json: {
    message: "Logout successful"
  }, status: :ok
  end


  # path:DELETE /api/user/id
  # delete user if current user is admin
  def destroy
    unless current_user.admin?
      return render json:{
        message:"Access Denied. Admin Only."
      }, status: :forbidden
    end

    user=User.find_by(id: params[:id])

    unless user
    return render json: {
      message: "User not found."
    }, status: :not_found
    end


    if user.destroy
      return render json: {
        message:"User deleted Successfully",
      },status: :ok
    else
      return render json:{
        message:"Unable to delete user."
      }, status: :unprocessable_entity
    end
  end

  # path:GET /api/users
  # display all users without pagination
  def index 
    unless current_user.admin?
      return render json:{
        message:"Access Denied. Admin Only."
      }, status: :forbidden
    end

    users=User.includes(:tasks).all 

    users = users.paginate(
      page: params[:page],
      per_page: 10
    )

        
    return render json: {
      message:"Users found Successfully.",
      users: users.map {|user| user_response(user)},
      pagination: {
        current_page:  users.current_page,
        total_pages:  users.total_pages,
        total_entries: users.total_entries,
        per_page: users.per_page
      }
    },status: :ok
    
  end

  # PATCH /api/users/:id
  # Admin or own profile
  def update
    # check user update its own i odata 
    # or check user is admin
    unless current_user.admin? || current_user.id == params[:id].to_i
      return render json: {
        message: "Access denied"
      }, status: :forbidden
    end

    # returns nil if user not found
    user=User.find_by(id: params[:id])

    # check user not found
    unless user
      return render json:{
        message:"User Not Found."
      },status: :not_found
    end

    # update data comes from frontend
    if user.update(user_params)
      return render json:{
        message:"User updated Successfully",
        # format the user data
        user:user_response(user)
      },status: :ok
    else
      return render json:{
        message:"Unable to update user.",
        errors: user.errors.full_messages
      },status: :unprocessable_entity
    end
  end

  # create new admin if admin login
  def create_admin
    unless current_user.admin?
      return render json:{
        message:"Access Denied. Only Admin."
      },status: :forbidden
    end

    user=User.new(user_params)

    user.role= :admin

    if user.save
      return render json:{
        message:"Admin created Successfully",
        user:{
          id: user.id,
          name:user.name,
          email:user.email,
          role:user.role
        }
      },status: :create
    else
      return render json:{
        message:"Unable to create admin.",
        error: user.errors.full_messages
      },status: :unprocessable_entity
    end
  end

  # display all users without pagination
  # path:GET /api/user
  def user_dashboard
    unless current_user.admin?
      return render json:{
        message:"Access Denied. Only Admin."
      },status: :forbidden
    end

    users=User.includes(:tasks).all

    return render json: {
      message:"Users found Successfully.",
      users: users.map {|user| user_response(user)},
    },status: :ok
  end

  # private method
  private

    # collect all data here
    # user_params -> helper method
    def user_params
      # params	-> Incoming request parameters.
      # .permit	-> Allows permission only for specified parameters.
      params.permit(
        :name,
        :email,
        :password,
        :password_confirmation,
        :role
      )
    end

    def user_response(user)
      {
        id: user.id,
        name: user.name,
        email: user.email,
        role: user.role, 

        tasks:user.tasks.map do |task|
        {
          id:task.id,
          title:task.title,
          description:task.description,
          status:task.status,
          priority:task.priority,
          due_date:task.due_date
        }
        end
      }
    end
end
