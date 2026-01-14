# frozen_string_literal: true

module TaskFlow
  module Models
    # Task model using Sequel
    class Task < Sequel::Model(TaskFlow.db[:tasks])
      plugin :timestamps, update_on_create: true
      plugin :validation_helpers

      PRIORITY_RANGE = (1..5).freeze
      DATE_FORMAT = /\A\d{4}-\d{2}-\d{2}\z/

      def validate
        super
        validates_presence :title, message: 'is required'
        validates_min_length 1, :title, message: 'cannot be empty'

        if priority
          unless PRIORITY_RANGE.cover?(priority)
            errors.add(:priority, 'must be between 1 and 5')
          end
        end

        validate_due_date if due_date
      end

      def before_save
        self.updated_at = Time.now
        super
      end

      def before_create
        self.created_at ||= Time.now
        self.completed ||= false
        self.priority ||= 3
        super
      end

      def complete!
        update(completed: true, completed_at: Time.now)
      end

      def reopen!
        update(completed: false, completed_at: nil)
      end

      def overdue?
        return false if completed || due_date.nil?

        due_date < Date.today
      end

      def to_hash
        {
          id: id,
          title: title,
          description: description,
          priority: priority,
          due_date: due_date&.to_s,
          completed: completed,
          completed_at: completed_at&.iso8601,
          created_at: created_at&.iso8601,
          updated_at: updated_at&.iso8601
        }
      end

      def to_json(*_args)
        to_hash.to_json
      end

      private

      def validate_due_date
        return if due_date.is_a?(Date)

        begin
          Date.parse(due_date.to_s)
        rescue ArgumentError
          errors.add(:due_date, 'must be a valid date in YYYY-MM-DD format')
        end
      end
    end
  end
end
