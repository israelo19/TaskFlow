# frozen_string_literal: true

require 'sinatra/base'
require 'sinatra/json'

module TaskFlow
  # Sinatra REST API application
  class API < Sinatra::Base
    configure do
      set :show_exceptions, false
      set :raise_errors, false
      set :dump_errors, false
    end

    before do
      content_type :json
    end

    # Parse JSON body for POST/PUT requests
    before do
      next unless request.content_type&.include?('application/json')
      next if request.body.nil?

      body = request.body.read
      next if body.empty?

      begin
        @json_body = JSON.parse(body, symbolize_names: true)
      rescue JSON::ParserError => e
        halt 400, error_response('Invalid JSON', parsing_error: e.message).to_json
      end
    end

    helpers do
      def json_body
        @json_body || {}
      end

      def success_response(data)
        { success: true, data: data }
      end

      def error_response(message, details = {})
        { success: false, error: { message: message, details: details } }
      end

      def task_params
        json_body.slice(:title, :description, :priority, :due_date, :completed)
      end
    end

    # Health check
    get '/health' do
      json success_response(status: 'ok')
    end

    # List all tasks with filtering
    get '/tasks' do
      tasks = Services::TaskService.all(
        q: params[:q],
        completed: params[:completed],
        priority: params[:priority],
        due_before: params[:due_before],
        due_after: params[:due_after],
        sort: params[:sort],
        order: params[:order]
      )

      json success_response(tasks.map(&:to_hash))
    end

    # Get single task
    get '/tasks/:id' do
      task = Services::TaskService.find(params[:id])
      json success_response(task.to_hash)
    rescue Services::TaskService::NotFoundError => e
      content_type :json
      halt 404, error_response(e.message).to_json
    rescue StandardError => e
      content_type :json
      halt 500, error_response("Internal error: #{e.class} - #{e.message}").to_json
    end

    # Create task
    post '/tasks' do
      validate_required_fields!

      task = Services::TaskService.create(task_params)
      status 201
      json success_response(task.to_hash)
    rescue Services::TaskService::ValidationError => e
      halt 422, { 'Content-Type' => 'application/json' }, error_response('Validation failed', e.errors).to_json
    end

    # Update task
    put '/tasks/:id' do
      task = Services::TaskService.update(params[:id], task_params)
      json success_response(task.to_hash)
    rescue Services::TaskService::NotFoundError => e
      halt 404, { 'Content-Type' => 'application/json' }, error_response(e.message).to_json
    rescue Services::TaskService::ValidationError => e
      halt 422, { 'Content-Type' => 'application/json' }, error_response('Validation failed', e.errors).to_json
    end

    # Delete task
    delete '/tasks/:id' do
      Services::TaskService.delete(params[:id])
      status 204
      body ''
    rescue Services::TaskService::NotFoundError => e
      halt 404, { 'Content-Type' => 'application/json' }, error_response(e.message).to_json
    end

    # Analytics endpoint
    get '/analytics' do
      analytics = Services::TaskService.analytics
      json success_response(analytics)
    end

    # Error handlers
    error 400 do
      json error_response('Bad request')
    end

    error 404 do
      json error_response('Not found')
    end

    error 500 do
      json error_response('Internal server error')
    end

    not_found do
      json error_response('Endpoint not found')
    end

    private

    def validate_required_fields!
      return if json_body[:title] && !json_body[:title].to_s.strip.empty?

      halt 422, error_response('Validation failed', title: ['is required']).to_json
    end
  end
end
