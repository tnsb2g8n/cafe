module Api
  class TasksController < ApplicationController
    before_action :set_task, only: %i[show update destroy]

    # ai=1 のときは q を自然文として扱い、AIで検索条件に変換して絞り込む
    def index
      ai_search = params[:ai].present? && params[:q].present?
      return if ai_search && !ai_search_available?

      if ai_search
        result = TaskSearch.new.call(params[:q])
        searched, ai_summary = result.scope, result.summary
      else
        searched = Task.search(params[:q])
      end

      counts = Task.statuses.keys.index_with(0).merge(searched.group(:status).count)
      tasks = searched.with_status(params[:status]).sorted_by(params[:sort])

      render json: { tasks: tasks.map { TaskSerializer.call(it) }, counts: counts, ai_summary: ai_summary }
    rescue ClaudeApi::Error => e
      render json: { error: e.message }, status: :bad_gateway
    end

    def show
      render json: TaskSerializer.call(@task)
    end

    def create
      task = Task.new(task_params)

      if task.save
        render json: TaskSerializer.call(task), status: :created
      else
        render_errors(task)
      end
    end

    def update
      if @task.update(task_params)
        render json: TaskSerializer.call(@task)
      else
        render_errors(@task)
      end
    end

    def destroy
      @task.destroy!
      head :no_content
    end

    private

    # 使えない場合はエラーを返して false
    def ai_search_available?
      if !ClaudeApi.configured?
        render json: { error: "AI検索を使うには ANTHROPIC_API_KEY の設定が必要です。.env に設定してコンテナを再起動してください。" },
               status: :service_unavailable
      elsif params[:q].to_s.strip.length > TaskSearch::MAX_QUERY_LENGTH
        render json: { error: "AI検索の検索文は#{TaskSearch::MAX_QUERY_LENGTH}文字以内で入力してください。" },
               status: :unprocessable_entity
      end
      !performed?
    end

    def set_task
      @task = Task.find(params[:id])
    end

    def task_params
      params.expect(task: %i[title description status priority due_on])
    end
  end
end
