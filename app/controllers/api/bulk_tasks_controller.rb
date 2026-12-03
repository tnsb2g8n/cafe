module Api
  class BulkTasksController < ApplicationController
    def create
      form = BulkTaskForm.new(form_params)

      if form.save
        render json: { created_count: form.title_lines.size }, status: :created
      else
        render_errors(form)
      end
    end

    private

    def form_params
      params.expect(bulk_task: %i[titles priority due_on])
    end
  end
end
