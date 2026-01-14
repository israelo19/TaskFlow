# TaskFlow

A full-featured task management system built in Ruby with both CLI and REST API interfaces.

## Features

- **REST API** - Full RESTful API using Sinatra with JSON responses
- **CLI Interface** - Command-line interface using Thor for terminal-based task management
- **SQLite Database** - Persistent storage with Sequel ORM
- **Task Prioritization** - Priority levels 1-5 for task organization
- **Due Date Tracking** - Set and track due dates with overdue detection
- **Search Functionality** - Search tasks by title or description
- **Completion Analytics** - Track completion rates, overdue tasks, and more
- **Full CRUD Operations** - Create, Read, Update, Delete tasks via API and CLI

## Requirements

- Ruby >= 3.0.0
- Bundler

## Installation

1. Clone the repository:
```bash
cd TaskFlow
```

2. Install dependencies:
```bash
bundle install
```

3. Set up the database:
```bash
bundle exec ruby bin/migrate
```

4. (Optional) Seed sample data:
```bash
bundle exec ruby bin/seed
```

## Database Migrations

The project uses Sequel migrations. Migrations are stored in `db/migrate/`.

```bash
# Run migrations
bundle exec ruby bin/migrate

# Migrations run automatically when using CLI or starting the API
```

## Running the CLI

Make the CLI executable:
```bash
chmod +x bin/taskflow
```

### CLI Commands

```bash
# Add a new task
bundle exec bin/taskflow add --title "My Task" --description "Task description" --priority 4 --due 2025-02-01

# List all tasks
bundle exec bin/taskflow list

# List with filters
bundle exec bin/taskflow list --completed false --sort due_date --order asc
bundle exec bin/taskflow list --q "search term"
bundle exec bin/taskflow list --priority 5

# Show task details
bundle exec bin/taskflow show 1

# Update a task
bundle exec bin/taskflow update 1 --title "Updated Title" --priority 5
bundle exec bin/taskflow update 1 --completed true

# Mark task as completed
bundle exec bin/taskflow complete 1

# Reopen a completed task
bundle exec bin/taskflow reopen 1

# Delete a task
bundle exec bin/taskflow delete 1

# View analytics
bundle exec bin/taskflow analytics
```

## Running the REST API

Start the API server:
```bash
bundle exec rackup
```

The API will be available at `http://localhost:9292`.

For development with auto-reload:
```bash
bundle exec rackup -o 0.0.0.0 -p 9292
```

## API Endpoints

### Health Check

```bash
curl http://localhost:9292/health
```

Response:
```json
{
  "success": true,
  "data": { "status": "ok" }
}
```

### List Tasks

```bash
# Get all tasks
curl http://localhost:9292/tasks

# With filters
curl "http://localhost:9292/tasks?completed=false"
curl "http://localhost:9292/tasks?priority=5"
curl "http://localhost:9292/tasks?q=search+term"
curl "http://localhost:9292/tasks?due_before=2025-02-01"
curl "http://localhost:9292/tasks?due_after=2025-01-01"
curl "http://localhost:9292/tasks?sort=priority&order=desc"
```

Query Parameters:
- `q` - Search term (searches title and description, case-insensitive)
- `completed` - Filter by completion status (`true` or `false`)
- `priority` - Filter by priority (1-5)
- `due_before` - Tasks due before date (YYYY-MM-DD)
- `due_after` - Tasks due after date (YYYY-MM-DD)
- `sort` - Sort by field (`due_date`, `priority`, `created_at`)
- `order` - Sort order (`asc`, `desc`)

### Get Single Task

```bash
curl http://localhost:9292/tasks/1
```

Response:
```json
{
  "success": true,
  "data": {
    "id": 1,
    "title": "Task Title",
    "description": "Task description",
    "priority": 3,
    "due_date": "2025-02-01",
    "completed": false,
    "completed_at": null,
    "created_at": "2025-01-12T10:00:00Z",
    "updated_at": "2025-01-12T10:00:00Z"
  }
}
```

### Create Task

```bash
curl -X POST http://localhost:9292/tasks \
  -H "Content-Type: application/json" \
  -d '{
    "title": "New Task",
    "description": "Task description",
    "priority": 4,
    "due_date": "2025-02-01"
  }'
```

Response (201 Created):
```json
{
  "success": true,
  "data": {
    "id": 1,
    "title": "New Task",
    "description": "Task description",
    "priority": 4,
    "due_date": "2025-02-01",
    "completed": false,
    "completed_at": null,
    "created_at": "2025-01-12T10:00:00Z",
    "updated_at": "2025-01-12T10:00:00Z"
  }
}
```

### Update Task

```bash
curl -X PUT http://localhost:9292/tasks/1 \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Updated Title",
    "priority": 5,
    "completed": true
  }'
```

When `completed` changes from `false` to `true`, `completed_at` is automatically set.
When `completed` changes from `true` to `false`, `completed_at` is cleared.

### Delete Task

```bash
curl -X DELETE http://localhost:9292/tasks/1
```

Response: 204 No Content

### Analytics

```bash
curl http://localhost:9292/analytics
```

Response:
```json
{
  "success": true,
  "data": {
    "total": 10,
    "completed": 3,
    "open": 7,
    "overdue": 2,
    "by_priority": {
      "1": 2,
      "2": 1,
      "3": 4,
      "4": 2,
      "5": 1
    },
    "upcoming_due": [
      {
        "id": 1,
        "title": "Task 1",
        "due_date": "2025-01-13"
      }
    ]
  }
}
```

## Error Responses

### 400 Bad Request
Invalid JSON body:
```json
{
  "success": false,
  "error": {
    "message": "Invalid JSON",
    "details": { "parsing_error": "..." }
  }
}
```

### 404 Not Found
Task not found:
```json
{
  "success": false,
  "error": {
    "message": "Task with id 999 not found",
    "details": {}
  }
}
```

### 422 Unprocessable Entity
Validation errors:
```json
{
  "success": false,
  "error": {
    "message": "Validation failed",
    "details": {
      "title": ["is required"],
      "priority": ["must be between 1 and 5"]
    }
  }
}
```

## Running Tests

```bash
# Run all tests
bundle exec rspec

# Run with documentation format
bundle exec rspec --format documentation

# Run specific test files
bundle exec rspec spec/models/
bundle exec rspec spec/api/
bundle exec rspec spec/services/
```

## Project Structure

```
TaskFlow/
├── Gemfile                 # Ruby dependencies
├── config.ru               # Rack configuration for Sinatra
├── bin/
│   ├── taskflow            # CLI entry point
│   ├── migrate             # Database migration script
│   └── seed                # Sample data seeder
├── db/
│   └── migrate/
│       └── 001_create_tasks.rb  # Database schema
├── lib/
│   ├── taskflow.rb         # Main module and DB setup
│   └── taskflow/
│       ├── api.rb          # Sinatra REST API
│       ├── cli.rb          # Thor CLI interface
│       ├── models/
│       │   └── task.rb     # Task model (Sequel)
│       └── services/
│           └── task_service.rb  # Business logic
└── spec/
    ├── spec_helper.rb      # RSpec configuration
    ├── factories/
    │   └── tasks.rb        # FactoryBot factories
    ├── api/
    │   └── tasks_api_spec.rb
    ├── models/
    │   └── task_spec.rb
    └── services/
        └── task_service_spec.rb
```

## Data Model

### Task

| Field        | Type      | Description                    |
|--------------|-----------|--------------------------------|
| id           | Integer   | Primary key                    |
| title        | String    | Task title (required)          |
| description  | Text      | Task description (optional)    |
| priority     | Integer   | 1-5, default 3                 |
| due_date     | Date      | Due date (optional)            |
| completed    | Boolean   | Completion status, default false|
| completed_at | DateTime  | When task was completed        |
| created_at   | DateTime  | Creation timestamp             |
| updated_at   | DateTime  | Last update timestamp          |

## Environment Variables

- `TASKFLOW_ENV` - Environment (`development`, `test`, `production`). Default: `development`

## License

MIT License
