# frozen_string_literal: true

require 'spec_helper'

RSpec.describe TaskFlow::API do
  let(:json_response) { JSON.parse(last_response.body, symbolize_names: true) }

  describe 'GET /health' do
    it 'returns ok status' do
      get '/health'

      expect(last_response.status).to eq(200)
      expect(json_response[:success]).to be true
      expect(json_response[:data][:status]).to eq('ok')
    end
  end

  describe 'GET /tasks' do
    before do
      create(:task, title: 'Task 1')
      create(:task, title: 'Task 2')
    end

    it 'returns all tasks' do
      get '/tasks'

      expect(last_response.status).to eq(200)
      expect(json_response[:success]).to be true
      expect(json_response[:data].size).to eq(2)
    end

    it 'filters by search query' do
      get '/tasks', q: 'Task 1'

      expect(last_response.status).to eq(200)
      expect(json_response[:data].size).to eq(1)
      expect(json_response[:data].first[:title]).to eq('Task 1')
    end

    it 'filters by completed status' do
      create(:task, :completed, title: 'Completed')
      get '/tasks', completed: 'true'

      expect(last_response.status).to eq(200)
      expect(json_response[:data].size).to eq(1)
    end

    it 'filters by priority' do
      create(:task, priority: 5, title: 'High priority')
      get '/tasks', priority: '5'

      expect(last_response.status).to eq(200)
      expect(json_response[:data].all? { |t| t[:priority] == 5 }).to be true
    end

    it 'filters by due_before' do
      create(:task, due_date: Date.today - 5, title: 'Past')
      create(:task, due_date: Date.today + 5, title: 'Future')

      get '/tasks', due_before: Date.today.to_s

      expect(last_response.status).to eq(200)
      expect(json_response[:data].any? { |t| t[:title] == 'Past' }).to be true
      expect(json_response[:data].none? { |t| t[:title] == 'Future' }).to be true
    end

    it 'sorts by priority' do
      get '/tasks', sort: 'priority', order: 'desc'

      expect(last_response.status).to eq(200)
    end
  end

  describe 'GET /tasks/:id' do
    it 'returns a task' do
      task = create(:task, title: 'Test Task')

      get "/tasks/#{task.id}"

      expect(last_response.status).to eq(200)
      expect(json_response[:success]).to be true
      expect(json_response[:data][:title]).to eq('Test Task')
    end

    it 'returns 404 for non-existent task' do
      get '/tasks/99999'

      expect(last_response.status).to eq(404)
      expect(json_response[:success]).to be false
    end
  end

  describe 'POST /tasks' do
    let(:valid_params) do
      { title: 'New Task', description: 'A description', priority: 4 }
    end

    it 'creates a task with valid params' do
      post '/tasks', valid_params.to_json, 'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(201)
      expect(json_response[:success]).to be true
      expect(json_response[:data][:title]).to eq('New Task')
      expect(json_response[:data][:priority]).to eq(4)
    end

    it 'returns 422 for missing title' do
      post '/tasks', { description: 'No title' }.to_json, 'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(422)
      expect(json_response[:success]).to be false
      expect(json_response[:error][:details]).to have_key(:title)
    end

    it 'returns 422 for invalid priority' do
      post '/tasks', { title: 'Test', priority: 10 }.to_json, 'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(422)
      expect(json_response[:success]).to be false
    end

    it 'returns 400 for invalid JSON' do
      post '/tasks', 'not json', 'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(400)
      expect(json_response[:success]).to be false
    end

    it 'creates task with due date' do
      params = valid_params.merge(due_date: '2025-12-31')
      post '/tasks', params.to_json, 'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(201)
      expect(json_response[:data][:due_date]).to eq('2025-12-31')
    end
  end

  describe 'PUT /tasks/:id' do
    let!(:task) { create(:task, title: 'Original', completed: false) }

    it 'updates a task' do
      put "/tasks/#{task.id}", { title: 'Updated' }.to_json, 'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(200)
      expect(json_response[:data][:title]).to eq('Updated')
    end

    it 'sets completed_at when completing' do
      put "/tasks/#{task.id}", { completed: true }.to_json, 'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(200)
      expect(json_response[:data][:completed]).to be true
      expect(json_response[:data][:completed_at]).not_to be_nil
    end

    it 'clears completed_at when reopening' do
      task.complete!

      put "/tasks/#{task.id}", { completed: false }.to_json, 'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(200)
      expect(json_response[:data][:completed]).to be false
      expect(json_response[:data][:completed_at]).to be_nil
    end

    it 'returns 404 for non-existent task' do
      put '/tasks/99999', { title: 'Update' }.to_json, 'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(404)
    end

    it 'returns 422 for invalid data' do
      put "/tasks/#{task.id}", { priority: 10 }.to_json, 'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(422)
    end
  end

  describe 'DELETE /tasks/:id' do
    it 'deletes a task' do
      task = create(:task)

      delete "/tasks/#{task.id}"

      expect(last_response.status).to eq(204)
      expect(last_response.body).to be_empty
    end

    it 'returns 404 for non-existent task' do
      delete '/tasks/99999'

      expect(last_response.status).to eq(404)
    end
  end

  describe 'GET /analytics' do
    before do
      create(:task)
      create(:task, :completed)
      create(:task, :overdue)
    end

    it 'returns analytics data' do
      get '/analytics'

      expect(last_response.status).to eq(200)
      expect(json_response[:success]).to be true
      expect(json_response[:data][:total]).to eq(3)
      expect(json_response[:data][:completed]).to eq(1)
      expect(json_response[:data][:open]).to eq(2)
      expect(json_response[:data][:overdue]).to eq(1)
      expect(json_response[:data][:by_priority]).to be_a(Hash)
      expect(json_response[:data][:upcoming_due]).to be_an(Array)
    end
  end

  describe 'response envelope' do
    it 'returns success envelope on success' do
      get '/health'

      expect(json_response).to have_key(:success)
      expect(json_response).to have_key(:data)
      expect(json_response[:success]).to be true
    end

    it 'returns error envelope on failure' do
      get '/tasks/99999'

      expect(json_response).to have_key(:success)
      expect(json_response).to have_key(:error)
      expect(json_response[:success]).to be false
      expect(json_response[:error]).to have_key(:message)
    end
  end

  describe 'not found route' do
    it 'returns 404 for unknown routes' do
      get '/unknown'

      expect(last_response.status).to eq(404)
      expect(json_response[:success]).to be false
    end
  end
end
