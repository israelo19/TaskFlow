# frozen_string_literal: true

require 'spec_helper'

RSpec.describe TaskFlow::Models::Task do
  describe 'validations' do
    it 'requires a title' do
      task = described_class.new(title: nil)
      expect(task.valid?).to be false
      expect(task.errors[:title]).not_to be_empty
    end

    it 'requires title to be non-empty' do
      task = described_class.new(title: '')
      expect(task.valid?).to be false
      expect(task.errors[:title]).not_to be_empty
    end

    it 'validates priority is between 1 and 5' do
      task = described_class.new(title: 'Test', priority: 6)
      expect(task.valid?).to be false
      expect(task.errors[:priority]).not_to be_empty
    end

    it 'allows valid priority values' do
      (1..5).each do |priority|
        task = described_class.new(title: 'Test', priority: priority)
        expect(task.valid?).to be true
      end
    end

    it 'is valid with just a title' do
      task = described_class.new(title: 'Test Task')
      expect(task.valid?).to be true
    end
  end

  describe 'defaults' do
    it 'sets default priority to 3' do
      task = described_class.create(title: 'Test')
      expect(task.priority).to eq(3)
    end

    it 'sets default completed to false' do
      task = described_class.create(title: 'Test')
      expect(task.completed).to be false
    end
  end

  describe '#complete!' do
    it 'marks the task as completed' do
      task = create(:task)
      task.complete!

      expect(task.completed).to be true
      expect(task.completed_at).not_to be_nil
    end
  end

  describe '#reopen!' do
    it 'reopens a completed task' do
      task = create(:task, :completed)
      task.reopen!

      expect(task.completed).to be false
      expect(task.completed_at).to be_nil
    end
  end

  describe '#overdue?' do
    it 'returns true for overdue tasks' do
      task = create(:task, :overdue)
      expect(task.overdue?).to be true
    end

    it 'returns false for completed tasks' do
      task = create(:task, :completed, due_date: Date.today - 5)
      expect(task.overdue?).to be false
    end

    it 'returns false for tasks without due date' do
      task = create(:task, :no_due_date)
      expect(task.overdue?).to be false
    end

    it 'returns false for future tasks' do
      task = create(:task, due_date: Date.today + 5)
      expect(task.overdue?).to be false
    end
  end

  describe '#to_hash' do
    it 'returns a hash representation' do
      task = create(:task, title: 'Test Task')
      hash = task.to_hash

      expect(hash[:id]).to eq(task.id)
      expect(hash[:title]).to eq('Test Task')
      expect(hash).to have_key(:description)
      expect(hash).to have_key(:priority)
      expect(hash).to have_key(:due_date)
      expect(hash).to have_key(:completed)
      expect(hash).to have_key(:created_at)
      expect(hash).to have_key(:updated_at)
    end
  end
end
