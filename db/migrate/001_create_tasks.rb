# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:tasks) do
      primary_key :id
      String :title, null: false
      String :description, text: true
      Integer :priority, default: 3
      Date :due_date
      TrueClass :completed, default: false
      DateTime :completed_at
      DateTime :created_at
      DateTime :updated_at

      # Indexes for search and filtering
      index :title
      index :due_date
      index :completed
      index :priority
      index %i[completed due_date], name: :idx_completed_due_date
    end
  end
end
