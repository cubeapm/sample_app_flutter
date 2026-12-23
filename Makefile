# Common tasks. Run `make help` to list them.

PKG := com.cubeapm.cubeshop.flutter
# iOS simulator to use. List them with: xcrun simctl list devices available
DEVICE ?= iPhone 17
# The New Relic settings, read when the app is built (see .env.example).
DEFINES := $(if $(wildcard .env),--dart-define-from-file=.env)

.PHONY: help backend backend-stop deps run-android run-ios scenario-android scenario-ios anr background-android background-ios

help: ## List the available targets
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "  %-20s %s\n", $$1, $$2}'

backend: ## Start the sample backend on port 8000
	docker compose up -d --build

backend-stop: ## Stop the sample backend
	docker compose down

deps: ## Install Dart dependencies
	flutter pub get

run-android: ## Build a release build, install and launch it on the emulator or device
	adb reverse tcp:8000 tcp:8000
	flutter build apk --release $(DEFINES)
	adb install -r build/app/outputs/flutter-apk/app-release.apk
	adb shell am start -n $(PKG)/.MainActivity

run-ios: ## Build a debug build, install and launch it on the simulator
	flutter build ios --simulator --debug $(DEFINES)
	xcrun simctl boot "$(DEVICE)" 2>/dev/null || true
	-open "$$(dirname "$$(xcrun --find xcodebuild)")/../../Applications/Simulator.app"
	xcrun simctl install "$(DEVICE)" build/ios/iphonesimulator/Runner.app
	xcrun simctl launch "$(DEVICE)" $(PKG)

scenario-android: ## Run a scenario on Android, e.g. make scenario-android S=http-server-error
	@test -n "$(S)" || (echo "usage: make scenario-android S=<id>  (ids are listed in README)"; exit 1)
	adb shell am start -a android.intent.action.VIEW -d "cubeshop-flutter://scenario/$(S)" $(PKG)

scenario-ios: ## Run a scenario on the iOS simulator, e.g. make scenario-ios S=http-server-error
	@test -n "$(S)" || (echo "usage: make scenario-ios S=<id>  (ids are listed in README)"; exit 1)
	xcrun simctl spawn "$(DEVICE)" notifyutil -p "$(PKG).scenario.$(S)"

anr: ## Android: produce a real ANR and close the app from the ANR dialog
	./scripts/anr.sh

background-android: ## Send the app to the background on Android (sends buffered data)
	adb shell input keyevent KEYCODE_HOME

background-ios: ## Send the app to the background on iOS (sends buffered data)
	xcrun simctl launch "$(DEVICE)" com.apple.Preferences
