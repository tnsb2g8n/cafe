class BulkTasksController < ApplicationController
  def new
    @form = BulkTaskForm.new
  end

  def create
    @form = BulkTaskForm.new(form_params)

    if @form.save
      redirect_to tasks_path, notice: "#{@form.title_lines.size}件のタスクを作成しました"
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def form_params
    params.expect(bulk_task: %i[titles priority due_on])
  end
end
