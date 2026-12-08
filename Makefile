ENV ?= dev
SIM ?= iPhone 17
DERIVED := build
XCODEBUILD := xcodebuild -project App.xcodeproj -scheme App \
	-destination 'platform=iOS Simulator,name=$(SIM)' -derivedDataPath $(DERIVED) -quiet

.PHONY: setup generate doctor build test run test-backend deploy-backend push beta release new-app

setup:
	@command -v xcodegen >/dev/null || brew install xcodegen
	@test -f .env.dev || cp .env.example .env.dev
	@test -f .env.prod || cp .env.example .env.prod
	@test -f .env.server.dev || cp .env.server.example .env.server.dev
	@test -f .env.server.prod || cp .env.server.example .env.server.prod
	@$(MAKE) --no-print-directory generate

generate:
	@python3 scripts/configure.py $(ENV)
	@xcodegen generate --quiet

doctor:
	@python3 scripts/doctor.py $(if $(STRICT),--strict)

build: generate
	$(XCODEBUILD) build

test: generate
	@rm -rf build/TestResults.xcresult
	@$(XCODEBUILD) -resultBundlePath build/TestResults.xcresult test; status=$$?; \
		python3 scripts/test_summary.py; exit $$status

run: build
	@xcrun simctl boot '$(SIM)' 2>/dev/null || true
	@open -a Simulator
	@xcrun simctl install '$(SIM)' $(DERIVED)/Build/Products/Debug-iphonesimulator/App.app
	@xcrun simctl launch '$(SIM)' "$$(sed -n 's/^APP_BUNDLE_ID = //p' Config/Generated.xcconfig)"

# Needs Docker. Resets the local database.
test-backend:
	@supabase start >/dev/null
	@supabase db reset >/dev/null
	@supabase test db
	@python3 scripts/test_backend.py

deploy-backend:
	@python3 scripts/deploy_backend.py $(ENV)

# make push ARGS='--title Hi --body There --user <id> --yes'
push:
	@python3 scripts/push.py --env $(ENV) $(ARGS)

# Both upload to Apple, always with the production environment.
beta:
	@python3 scripts/release.py beta

release:
	@python3 scripts/release.py release

# make new-app ARGS='--name "My App" --bundle-id com.company.myapp --dir ../my-app'
new-app:
	@python3 scripts/new_app.py $(ARGS)
