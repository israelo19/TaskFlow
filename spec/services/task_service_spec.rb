# frozen_string_literal: true

require 'spec_helper'

RSpec.describe TaskFlow::Services::TaskService do
  describe '.all' do
    before do
      create(:task, title: 'First task', priority: 3)
      create(:task, title: 'Second task', priority: 5)
      create(:task, :completed, title: 'Completed task')
    end

    it 'returns all tasks' do
      tasks = described_class.all
      expect(tasks.size).to eq(3)
    end

    it 'filters by completed status' do
      tasks = described_class.all(completed: true)
      expect(tasks.size).to eq(1)
      expect(tasks.first.completed).to be true
    end

    it 'filters by priority' do
      tasks = described_class.all(priority: 5)
      expect(tasks.size).to eq(1)
      expect(tasks.first.priority).to eq(5)
    end

    it 'searches by title' do
      tasks = described_class.all(q: 'First')
      expect(tasks.size).to eq(1)
      expect(tasks.first.title).to eq('First task')
    end

    it 'searches case-insensitively' do
      tasks = described_class.all(q: 'FIRST')
      expect(tasks.size).to eq(1)
    end
  end

  describe '.all with date filters' do
    before do
      create(:task, title: 'Past due', due_date: Date.today - 5)
      create(:task, title: 'Today', due_date: Date.today)
      create(:task, title: 'Future', due_date: Date.today + 5)
    end

    it 'filters by due_before' do
      tasks = described_class.all(due_before: Date.today.to_s)
      expect(tasks.size).to eq(1)
      expect(tasks.first.title).to eq('Past due')
    end

    it 'filters by due_after' do
      tasks = described_class.all(due_after: Date.today.to_s)
      expect(tasks.size).to eq(1)
      expect(tasks.first.title).to eq('Future')
    end
  end

  describe '.all with sorting' do
    before do
      create(:task, title: 'Low priority', priority: 1, created_at: Time.now - 100)
      create(:task, title: 'High priority', priority: 5, created_at: Time.now)
    end

    it 'sorts by priority ascending' do
      tasks = described_class.all(sort: 'priority', order: 'asc')
      expect(tasks.first.priority).to eq(1)
    end

    it 'sorts by priority descending' do
      tasks = described_class.all(sort: 'priority', order: 'desc')
      expect(tasks.first.priority).to eq(5)
    end
  end

  describe '.find' do
    it 'returns a task by id' do
      task = create(:task)
      found = described_class.find(task.id)
      expect(found.id).to eq(task.id)
    end

    it 'raises NotFoundError for non-existent id' do
      expect { described_class.find(99_999) }
        .to raise_error(described_class::NotFoundError)
    end
  end

  describe '.create' do
    it 'creates a new task' do
      task = described_class.create(title: 'New Task', priority: 4)

      expect(task.id).not_to be_nil
      expect(task.title).to eq('New Task')
      expect(task.priority).to eq(4)
    end

    it 'raises ValidationError for invalid data' do
      expect { described_class.create(title: '', priority: 3) }
        .to raise_error(described_class::ValidationError)
    end

    it 'raises ValidationError for invalid priority' do
      expect { described_class.create(title: 'Test', priority: 10) }
        .to raise_error(described_class::ValidationError)
    end
  end

  describe '.update' do
    it 'updates task attributes' do
      task = create(:task, title: 'Original')
      updated = described_class.update(task.id, title: 'Updated')

      expect(updated.title).to eq('Updated')
    end

    it 'sets completed_at when completing a task' do
      task = create(:task)
      updated = described_class.update(task.id, completed: true)

      expect(updated.completed).to be true
      expect(updated.completed_at).not_to be_nil
    end

    it 'clears completed_at when reopening a task' do
      task = create(:task, :completed)
      updated = described_class.update(task.id, completed: false)

      expect(updated.completed).to be false
      expect(updated.completed_at).to be_nil
    end
  end

  describe '.delete' do
    it 'deletes a task' do
      task = create(:task)
      described_class.delete(task.id)

      expect { described_class.find(task.id) }
        .to raise_error(described_class::NotFoundError)
    end
  end

  describe '.complete' do
    it 'marks a task as completed' do
      task = create(:task)
      completed = described_class.complete(task.id)

      expect(completed.completed).to be true
    end
  end

  describe '.reopen' do
    it 'reopens a completed task' do
      task = create(:task, :completed)
      reopened = described_class.reopen(task.id)

      expect(reopened.completed).to be false
    end
  end

  describe '.analytics' do
    before do
      create(:task)
      create(:task, :completed)
      create(:task, :overdue)
      create(:task, priority: 5)
    end

    it 'returns analytics data' do
      analytics = described_class.analytics

      expect(analytics[:total]).to eq(4)
      expect(analytics[:completed]).to eq(1)
      expect(analytics[:open]).to eq(3)
      expect(analytics[:overdue]).to eq(1)
      expect(analytics[:by_priority]).to be_a(Hash)
      expect(analytics[:upcoming_due]).to be_an(Array)
    end
  end
end
