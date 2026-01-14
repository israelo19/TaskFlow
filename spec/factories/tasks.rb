# frozen_string_literal: true

FactoryBot.define do
  factory :task, class: 'TaskFlow::Models::Task' do
    title { Faker::Lorem.sentence(word_count: 3) }
    description { Faker::Lorem.paragraph }
    priority { rand(1..5) }
    due_date { Date.today + rand(1..30) }
    completed { false }
    completed_at { nil }
    created_at { Time.now }
    updated_at { Time.now }

    trait :completed do
      completed { true }
      completed_at { Time.now }
    end

    trait :overdue do
      due_date { Date.today - rand(1..7) }
      completed { false }
    end

    trait :high_priority do
      priority { 5 }
    end

    trait :low_priority do
      priority { 1 }
    end

    trait :no_due_date do
      due_date { nil }
    end

    skip_create
    initialize_with { TaskFlow::Models::Task.new(attributes) }

    after(:create) do |task|
      task.save
    end
  end
end
