# My own microservice project
This is a repository for an educational project within the course "DevOps CI/CD".

## Goal
Learn the basics of working with Git and GitHub.

## Lesson 3 — Bash Automation

**Branch:** `lesson-3`

Created a Bash script (`scripts/install_dev_tools.sh`) to automate the installation of development tools:

- Docker
- Docker Compose
- Python 3.9+
- Django via pip

The script checks whether each tool is already installed to avoid redundant installations. Django is installed in a Python virtual environment when needed.

### Usage

```bash
chmod u+x scripts/install_dev_tools.sh
./scripts/install_dev_tools.sh
```

Tested on Ubuntu 24.04 (WSL 2).

## Lesson 4 — Dockerized Django Project

**Branch:** `lesson-4`

Created a containerized Django project with three interconnected services:

- **Django** — web application.
- **PostgreSQL** — database and persistent data storage.
- **Nginx** — reverse proxy for HTTP requests.

All services are configured and managed using Docker Compose. Environment variables are used for application and database configuration.

### Technologies

Python 3.12, Django, PostgreSQL 16, Nginx, Docker, Docker Compose.

### Getting Started

Create the environment configuration:

```bash
cp .env.example .env
```

Build and start the containers:

```bash
docker compose up -d
```

Open the application at http://localhost.

### Useful Commands

```bash
# Check container status
docker compose ps

# Check database migrations
docker compose exec web python manage.py showmigrations

# Stop all services
docker compose down
```
