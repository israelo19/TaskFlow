# frozen_string_literal: true

require 'sequel'
require 'json'
require 'date'
require 'time'

# Main TaskFlow module
module TaskFlow
  class << self
    attr_accessor :db

    def root
      File.expand_path('..', __dir__)
    end

    def env
      ENV.fetch('TASKFLOW_ENV', 'development')
    end

    def database_path
      case env
      when 'test'
        File.join(root, 'db', 'taskflow_test.db')
      when 'production'
        File.join(root, 'db', 'taskflow_production.db')
      else
        File.join(root, 'db', 'taskflow_development.db')
      end
    end

    def setup_database
      db_dir = File.join(root, 'db')
      Dir.mkdir(db_dir) unless Dir.exist?(db_dir)

      @db = Sequel.sqlite(database_path)

      # Enable foreign keys
      @db.run('PRAGMA foreign_keys = ON')

      @db
    end

    def run_migrations
      Sequel.extension :migration
      migrations_path = File.join(root, 'db', 'migrate')
      Sequel::Migrator.run(db, migrations_path) if Dir.exist?(migrations_path)
    end

    def load_models
      require_relative 'taskflow/models/task'
    end

    def load_all
      load_models
      require_relative 'taskflow/services/task_service'
      require_relative 'taskflow/api'
      require_relative 'taskflow/cli'
    end
  end
end

# Setup database connection
TaskFlow.setup_database
