.PHONY: run app dmg check test snapshots

app: ## Build dist/Dito.app
	./scripts/bundle.sh

dmg: app ## Build dist/Dito.dmg, the file people download
	./scripts/dmg.sh

run: app ## Build and open the app
	open dist/Dito.app

test: ## Run the tests
	swift test

check: ## Everything that must pass before a commit
	./scripts/check-architecture.sh
	swift test

snapshots: ## Draw every screen into dist/snapshots
	DITO_SNAPSHOTS="$(CURDIR)/dist/snapshots" swift test --filter SnapshotTests
