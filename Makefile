# Production Monitoring Dashboard
#
# Everyday use:
#   make dev      first run, or after pulling changes
#   make run      just start the app
#   make reseed   put the data back to its documented state
#
# Run `make` on its own to list every target.

SHELL       := /bin/bash
PROJECT     := src/Pmd.Web
CONTAINER   := pmd-sql
SA_PASSWORD := Shadow!Pass123
SQLCMD      := docker exec -i $(CONTAINER) /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P '$(SA_PASSWORD)' -C
URL         := http://localhost:5000

.DEFAULT_GOAL := help
.PHONY: help dev up wait db reseed run build watch sql psql down clean status

help: ## List available targets
	@echo "Production Monitoring Dashboard"
	@echo
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-10s\033[0m %s\n", $$1, $$2}'
	@echo
	@echo "  App: $(URL)   Sign in: supervisor / super123"

# -----------------------------------------------------------------------------
# The one command that takes you from nothing to a running app.
# -----------------------------------------------------------------------------
dev: up db run ## Start the database, load it, then run the app

# -----------------------------------------------------------------------------
# Database
# -----------------------------------------------------------------------------
up: ## Start SQL Server in Docker and wait for it
	@docker compose up -d
	@$(MAKE) --no-print-directory wait

wait:
	@echo "Waiting for SQL Server..."
	@for i in $$(seq 1 30); do \
		if [ "$$(docker inspect --format '{{.State.Health.Status}}' $(CONTAINER) 2>/dev/null)" = "healthy" ]; then \
			echo "SQL Server is ready."; exit 0; \
		fi; \
		sleep 2; \
	done; \
	echo "SQL Server did not become healthy. Try: make status"; exit 1

# The .sql files are piped over stdin rather than bind-mounted: a mounted
# directory can serve the container a stale copy of a file with no error.
db: ## Apply schema, seed and stored procedures
	@for f in db/*.sql; do \
		echo "--> $$f"; \
		$(SQLCMD) -b -i /dev/stdin < "$$f" | grep -vE '^\(|^$$' || exit 1; \
	done

reseed: ## Reload seed data only (undo any scrap you logged)
	@$(SQLCMD) -b -i /dev/stdin < db/02_seed.sql | grep -vE '^\(|^$$'
	@echo "Alerts refresh on the scanner's next tick (within 30s)."

sql: ## Open an interactive sqlcmd shell on ShadowDb
	@docker exec -it $(CONTAINER) /opt/mssql-tools18/bin/sqlcmd \
		-S localhost -U sa -P '$(SA_PASSWORD)' -C -d ShadowDb

# -----------------------------------------------------------------------------
# Application
# -----------------------------------------------------------------------------
run: ## Run the app on http://localhost:5000
	@dotnet run --project $(PROJECT)

watch: ## Run with hot reload on C# changes
	@dotnet watch --project $(PROJECT) run

build: ## Compile without running
	@dotnet build

# -----------------------------------------------------------------------------
# Housekeeping
# -----------------------------------------------------------------------------
status: ## Show container and app health
	@docker compose ps
	@printf 'App at $(URL): '
	@curl -s -o /dev/null -w '%{http_code}\n' $(URL)/ 2>/dev/null || echo "not running"

down: ## Stop the database (keeps its data)
	@docker compose down

clean: ## Stop everything and delete the database volume and build output
	@docker compose down -v
	@rm -rf $(PROJECT)/bin $(PROJECT)/obj
	@echo "Gone. Run 'make dev' to start over."
