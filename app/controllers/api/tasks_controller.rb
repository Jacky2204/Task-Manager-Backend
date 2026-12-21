
module Api
  class TasksController < ApplicationController

    # GET /api/tasks
    # Display all tasks for admin and own tasks for user
    def index
      tasks = current_user.admin? ? Task.includes(:user).all : current_user.tasks.includes(:user)

      # handle records per page
      tasks = tasks.paginate(
          page: params[:page],
          per_page: 10
        )

      render json: {
        message: "Tasks fetched successfully",
        tasks: tasks.map {|task| task_json(task)},
        pagination: {
          current_page: tasks.current_page,
          total_pages: tasks.total_pages,
          total_entries: tasks.total_entries,
          per_page: tasks.per_page
        }
      }, status: :ok
    end

    # GET /api/tasks/:id
    # Display a single task
    def show
      task = find_task

      render json: {
        message: "Task found successfully",
        task: task_json(task)
      }, status: :ok
    end

    # POST /api/tasks
    # Create a new task
    def create
      task = current_user.tasks.build(task_params)

      if task.save
        render json: {
          message: "Task created successfully",
          task: task_json(task)
        }, status: :created
      else
        render json: {
          errors: task.errors.full_messages
        }, status: :unprocessable_entity
      end
    end

    # PATCH /api/tasks/:id
    # Update an existing task
    def update
      task = find_task

      if task.update(task_params)
        render json: {
          message: "Task updated successfully",
          task: task_json(task)
        }, status: :ok
      else
        render json: {
          errors: task.errors.full_messages
        }, status: :unprocessable_entity
      end
    end 

    # DELETE /api/tasks/:id
    # Delete an existing task
    def destroy
      task = find_task
      task.destroy

      render json: {
        message: "Task deleted successfully"
      }, status: :ok
    end

    # GET /api/task
    # Display all tasks without pagination
    def task_dashboard
      tasks = current_user.admin? ? Task.includes(:user).all : current_user.tasks.includes(:user)

      render json: {
        message: "Tasks fetched successfully",
        tasks: tasks.map {|task| task_json(task)},
      }, status: :ok
    end

    private

    # Strong parameters
    def task_params
      params.permit(
        :title,
        :description,
        :status,
        :priority,
        :due_date
      )
    end

    # Find task based on user role
    def find_task
      if current_user.admin?
        Task.find(params[:id])
      else
        current_user.tasks.find(params[:id])
      end
    end

     # Reusable task JSON structure
    def task_json(task)
      {
        id: task.id,
        title: task.title,
        description: task.description,
        status: task.status,
        priority: task.priority,
        due_date: task.due_date,
        user_id: task.user_id,
        user: {
          id: task.user.id,
          name: task.user.name,
          email: task.user.email
        }
      }
    end

     # Handle task not found
    rescue_from ActiveRecord::RecordNotFound do
      render json: {
        error: "Task not found."
      }, status: :not_found
    end

  end
end
