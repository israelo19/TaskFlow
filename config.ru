# frozen_string_literal: true

require_relative 'lib/taskflow'

# Run migrations on startup
TaskFlow.run_migrations

# Load all components
TaskFlow.load_all

run TaskFlow::API
