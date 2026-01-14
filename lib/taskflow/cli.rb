# frozen_string_literal: true

require 'thor'
require 'terminal-table'
require 'colorize'

module TaskFlow
  # Thor-based CLI for TaskFlow
  class CLI < Thor
    def self.exit_on_failure?
      true
    end

    desc 'add', 'Add a new task'
    option :title, type: :string, required: true, aliases: '-t', desc: 'Task title'
    option :description, type: :string, aliases: '-d', desc: 'Task description'
    option :priority, type: :numeric, aliases: '-p', desc: 'Priority (1-5, default: 3)'
    option :due, type: :string, aliases: '-D', desc: 'Due date (YYYY-MM-DD)'
    def add
      task = Services::TaskService.create(
        title: options[:title],
        description: options[:description],
        priority: options[:priority],
        due_date: options[:due]
      )
      puts '✓ Task created successfully!'.colorize(:green)
      display_task(task)
    rescue Services::TaskService::ValidationError => e
      display_errors(e.errors)
    end

    desc 'list', 'List all tasks'
    option :completed, type: :string, desc: 'Filter by completion status (true/false)'
    option :q, type: :string, desc: 'Search term'
    option :priority, type: :numeric, desc: 'Filter by priority'
    option :sort, type: :string, desc: 'Sort by (due_date, priority, created_at)'
    option :order, type: :string, desc: 'Sort order (asc, desc)'
    def list
      tasks = Services::TaskService.all(
        completed: options[:completed],
        q: options[:q],
        priority: options[:priority],
        sort: options[:sort],
        order: options[:order]
      )

      if tasks.empty?
        puts 'No tasks found.'.colorize(:yellow)
        return
      end

      display_tasks_table(tasks)
    end

    desc 'show ID', 'Show task details'
    def show(id)
      task = Services::TaskService.find(id)
      display_task_details(task)
    rescue Services::TaskService::NotFoundError => e
      puts "✗ #{e.message}".colorize(:red)
    end

    desc 'update ID', 'Update a task'
    option :title, type: :string, aliases: '-t', desc: 'Task title'
    option :description, type: :string, aliases: '-d', desc: 'Task description'
    option :priority, type: :numeric, aliases: '-p', desc: 'Priority (1-5)'
    option :due, type: :string, aliases: '-D', desc: 'Due date (YYYY-MM-DD)'
    option :completed, type: :string, desc: 'Completed (true/false)'
    def update(id)
      params = {}
      params[:title] = options[:title] if options[:title]
      params[:description] = options[:description] if options[:description]
      params[:priority] = options[:priority] if options[:priority]
      params[:due_date] = options[:due] if options[:due]
      params[:completed] = options[:completed] if options[:completed]

      if params.empty?
        puts 'No update parameters provided.'.colorize(:yellow)
        return
      end

      task = Services::TaskService.update(id, params)
      puts '✓ Task updated successfully!'.colorize(:green)
      display_task(task)
    rescue Services::TaskService::NotFoundError => e
      puts "✗ #{e.message}".colorize(:red)
    rescue Services::TaskService::ValidationError => e
      display_errors(e.errors)
    end

    desc 'delete ID', 'Delete a task'
    def delete(id)
      Services::TaskService.delete(id)
      puts '✓ Task deleted successfully!'.colorize(:green)
    rescue Services::TaskService::NotFoundError => e
      puts "✗ #{e.message}".colorize(:red)
    end

    desc 'complete ID', 'Mark a task as completed'
    def complete(id)
      task = Services::TaskService.complete(id)
      puts '✓ Task marked as completed!'.colorize(:green)
      display_task(task)
    rescue Services::TaskService::NotFoundError => e
      puts "✗ #{e.message}".colorize(:red)
    end

    desc 'reopen ID', 'Reopen a completed task'
    def reopen(id)
      task = Services::TaskService.reopen(id)
      puts '✓ Task reopened!'.colorize(:green)
      display_task(task)
    rescue Services::TaskService::NotFoundError => e
      puts "✗ #{e.message}".colorize(:red)
    end

    desc 'analytics', 'Show task analytics'
    def analytics
      data = Services::TaskService.analytics

      puts "\n📊 Task Analytics".colorize(:cyan).bold
      puts '─' * 40

      puts "\nOverview:".colorize(:white).bold
      puts "  Total tasks:     #{data[:total]}"
      puts "  Completed:       #{data[:completed].to_s.colorize(:green)}"
      puts "  Open:            #{data[:open].to_s.colorize(:blue)}"
      puts "  Overdue:         #{data[:overdue].to_s.colorize(:red)}"

      puts "\nBy Priority:".colorize(:white).bold
      data[:by_priority].each do |priority, count|
        bar = '█' * [count, 20].min
        puts "  Priority #{priority}: #{count.to_s.rjust(3)} #{bar.colorize(priority_color(priority))}"
      end

      if data[:upcoming_due].any?
        puts "\nUpcoming Due (Next 5):".colorize(:white).bold
        data[:upcoming_due].each do |task|
          due = task[:due_date]
          puts "  • #{task[:title]} (due: #{due})".colorize(:yellow)
        end
      end

      puts ''
    end

    private

    def display_task(task)
      status = task.completed ? '✓'.colorize(:green) : '○'.colorize(:yellow)
      puts "  [#{status}] ##{task.id}: #{task.title}"
    end

    def display_task_details(task)
      puts ''
      puts "Task ##{task.id}".colorize(:cyan).bold
      puts '─' * 40
      puts "Title:       #{task.title}"
      puts "Description: #{task.description || '(none)'}"
      puts "Priority:    #{task.priority} #{priority_indicator(task.priority)}"
      puts "Due Date:    #{task.due_date || '(none)'}"
      puts "Status:      #{task.completed ? 'Completed'.colorize(:green) : 'Open'.colorize(:yellow)}"
      puts "Completed:   #{task.completed_at&.strftime('%Y-%m-%d %H:%M') || '(not completed)'}"
      puts "Created:     #{task.created_at&.strftime('%Y-%m-%d %H:%M')}"
      puts "Updated:     #{task.updated_at&.strftime('%Y-%m-%d %H:%M')}"
      puts ''
    end

    def display_tasks_table(tasks)
      rows = tasks.map do |task|
        status = task.completed ? '✓'.colorize(:green) : '○'.colorize(:yellow)
        due = format_due_date(task)
        [
          task.id,
          status,
          truncate(task.title, 35),
          "P#{task.priority}",
          due,
          task.created_at&.strftime('%Y-%m-%d')
        ]
      end

      table = ::Terminal::Table.new(
        headings: %w[ID Status Title Pri Due Created],
        rows: rows,
        style: { border_x: '─', border_y: '│', border_i: '┼' }
      )

      puts ''
      puts table
      puts "#{tasks.size} task(s) found".colorize(:light_black)
      puts ''
    end

    def format_due_date(task)
      return '-' unless task.due_date

      date_str = task.due_date.to_s
      return date_str.colorize(:red) if task.overdue?
      return date_str.colorize(:yellow) if task.due_date == Date.today

      date_str
    end

    def truncate(string, max_length)
      return '' if string.nil?
      return string if string.length <= max_length

      "#{string[0...max_length - 3]}..."
    end

    def priority_indicator(priority)
      case priority
      when 1 then '⬇️  (lowest)'.colorize(:light_blue)
      when 2 then '↓  (low)'.colorize(:blue)
      when 3 then '→  (medium)'.colorize(:yellow)
      when 4 then '↑  (high)'.colorize(:light_red)
      when 5 then '⬆️  (highest)'.colorize(:red)
      else ''
      end
    end

    def priority_color(priority)
      case priority
      when 1 then :light_blue
      when 2 then :blue
      when 3 then :yellow
      when 4 then :light_red
      when 5 then :red
      else :white
      end
    end

    def display_errors(errors)
      puts '✗ Validation errors:'.colorize(:red)
      errors.each do |field, messages|
        messages.each do |message|
          puts "  • #{field}: #{message}"
        end
      end
    end
  end
end
