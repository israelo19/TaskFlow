# frozen_string_literal: true

source 'https://rubygems.org'

# Web framework
gem 'sinatra', '~> 2.2'
gem 'sinatra-contrib', '~> 2.2'
gem 'puma', '~> 5.6'
gem 'rack', '~> 2.2'

# Database
gem 'sequel', '~> 5.0'
gem 'sqlite3', '1.3.13'

# CLI
gem 'thor', '~> 1.2'
gem 'terminal-table', '~> 3.0'
gem 'colorize', '~> 0.8'

# JSON (bundled with Ruby)

group :development, :test do
  gem 'rspec', '~> 3.12'
  gem 'rack-test', '~> 2.0'
  gem 'database_cleaner-sequel', '~> 2.0'
  gem 'factory_bot', '~> 5.2.0'
  gem 'faker', '~> 2.18'
end

group :development do
  gem 'rubocop', '~> 1.25', require: false
  gem 'rubocop-rspec', '~> 2.8', require: false
end
