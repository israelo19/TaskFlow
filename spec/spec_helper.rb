# frozen_string_literal: true

ENV['TASKFLOW_ENV'] = 'test'

require_relative '../lib/taskflow'
require 'rack/test'
require 'database_cleaner/sequel'
require 'factory_bot'
require 'faker'

# Run migrations for test database
TaskFlow.run_migrations

# Load all components after migrations
TaskFlow.load_all

RSpec.configure do |config|
  config.include Rack::Test::Methods
  config.include FactoryBot::Syntax::Methods

  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.filter_run_when_matching :focus
  config.example_status_persistence_file_path = 'spec/examples.txt'
  config.disable_monkey_patching!
  config.warnings = true

  config.order = :random
  Kernel.srand config.seed

  config.before(:suite) do
    FactoryBot.find_definitions
    DatabaseCleaner[:sequel].strategy = :truncation
    DatabaseCleaner[:sequel].db = TaskFlow.db
  end

  config.before do
    DatabaseCleaner[:sequel].start
  end

  config.after do
    DatabaseCleaner[:sequel].clean
  end
end

def app
  TaskFlow::API
end
