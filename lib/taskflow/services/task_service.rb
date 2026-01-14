# frozen_string_literal: true

module TaskFlow
  module Services
    # Service class for task operations
    class TaskService
      class ValidationError < StandardError
        attr_reader :errors

        def initialize(errors)
          @errors = errors
          super('Validation failed')
        end
      end

      class NotFoundError < StandardError; end

      class << self
        def all(params = {})
          dataset = Models::Task.dataset

          dataset = apply_search(dataset, params[:q]) if params[:q]
          dataset = apply_completed_filter(dataset, params[:completed]) unless params[:completed].nil?
          dataset = apply_priority_filter(dataset, params[:priority]) if params[:priority]
          dataset = apply_due_date_filters(dataset, params)
          dataset = apply_sorting(dataset, params[:sort], params[:order])

          dataset.all
        end

        def find(id)
          task = Models::Task[id]
          raise NotFoundError, "Task with id #{id} not found" unless task

          task
        end

        def create(params)
          task = Models::Task.new(sanitize_params(params))

          unless task.valid?
            raise ValidationError, format_errors(task.errors)
          end

          task.save
          task
        end

        def update(id, params)
          task = find(id)
          sanitized = sanitize_params(params)

          # Handle completion state changes
          handle_completion_change(task, sanitized)

          task.set(sanitized)

          unless task.valid?
            raise ValidationError, format_errors(task.errors)
          end

          task.save
          task
        end

        def delete(id)
          task = find(id)
          task.destroy
          true
        end

        def complete(id)
          task = find(id)
          task.complete!
          task
        end

        def reopen(id)
          task = find(id)
          task.reopen!
          task
        end

        def analytics
          tasks = Models::Task.dataset
          today = Date.today

          total = tasks.count
          completed = tasks.where(completed: true).count
          open_count = tasks.where(completed: false).count
          overdue = tasks.where(completed: false)
                         .where { due_date < today }
                         .exclude(due_date: nil)
                         .count

          priority_breakdown = (1..5).to_h do |p|
            [p, tasks.where(priority: p).count]
          end

          upcoming = tasks.where(completed: false)
                          .exclude(due_date: nil)
                          .where { due_date >= today }
                          .order(:due_date)
                          .limit(5)
                          .all

          {
            total: total,
            completed: completed,
            open: open_count,
            overdue: overdue,
            by_priority: priority_breakdown,
            upcoming_due: upcoming.map(&:to_hash)
          }
        end

        private

        def apply_search(dataset, query)
          search_term = "%#{query.downcase}%"
          dataset.where(
            Sequel.lit(
              'LOWER(title) LIKE ? OR LOWER(description) LIKE ?',
              search_term,
              search_term
            )
          )
        end

        def apply_completed_filter(dataset, completed)
          completed_bool = case completed
                           when true, 'true', '1' then true
                           when false, 'false', '0' then false
                           else return dataset
                           end
          dataset.where(completed: completed_bool)
        end

        def apply_priority_filter(dataset, priority)
          dataset.where(priority: priority.to_i)
        end

        def apply_due_date_filters(dataset, params)
          if params[:due_before]
            date = parse_date(params[:due_before])
            dataset = dataset.where { due_date < date } if date
          end

          if params[:due_after]
            date = parse_date(params[:due_after])
            dataset = dataset.where { due_date > date } if date
          end

          dataset
        end

        def apply_sorting(dataset, sort_field, order)
          valid_sorts = %w[due_date priority created_at]
          sort_field = 'created_at' unless valid_sorts.include?(sort_field)

          order = order&.downcase == 'asc' ? :asc : :desc

          dataset.order(Sequel.send(order, sort_field.to_sym))
        end

        def sanitize_params(params)
          allowed = %i[title description priority due_date completed]
          result = {}

          allowed.each do |key|
            if params.key?(key)
              result[key] = sanitize_value(key, params[key])
            elsif params.key?(key.to_s)
              result[key] = sanitize_value(key, params[key.to_s])
            end
          end

          result
        end

        def sanitize_value(key, value)
          case key
          when :priority
            value&.to_i
          when :due_date
            parse_date(value)
          when :completed
            to_boolean(value)
          else
            value
          end
        end

        def parse_date(value)
          return nil if value.nil? || value.to_s.strip.empty?
          return value if value.is_a?(Date)

          Date.parse(value.to_s)
        rescue ArgumentError
          nil
        end

        def to_boolean(value)
          case value
          when true, 'true', '1', 1 then true
          when false, 'false', '0', 0 then false
          else
            nil
          end
        end

        def handle_completion_change(task, params)
          return unless params.key?(:completed)

          new_completed = params[:completed]
          old_completed = task.completed

          if new_completed && !old_completed
            params[:completed_at] = Time.now
          elsif !new_completed && old_completed
            params[:completed_at] = nil
          end
        end

        def format_errors(errors)
          errors.to_h { |field, messages| [field, messages] }
        end
      end
    end
  end
end
