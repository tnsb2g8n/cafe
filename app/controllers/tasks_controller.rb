class TasksController < ApplicationController
  before_action :set_task, only: %i[edit update destroy]

  def index
    searched = Task.search(params[:q])
    @counts = searched.group(:status).count
    @tasks = searched.with_status(params[:status]).sorted_by(params[:sort])
  end

  def new
    @task = Task.new
  end

  def edit
  end

  def create
    @task = Task.new(task_params)

    if @task.save
      redirect_to tasks_path, notice: "タスクを作成しました"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @task.update(task_params)
      redirect_to url_from(params[:return_to]) || tasks_path, notice: "タスクを更新しました"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @task.destroy!
    redirect_to tasks_path, notice: "タスクを削除しました", status: :see_other
  end

  private

  def set_task
    @task = Task.find(params[:id])
  end

  def task_params
    params.expect(task: %i[title description status priority due_on])
  end
end
