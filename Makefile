-include Signing/local.mk

PROFILES_FOLDER ?= $(HOME)/Library/Developer/Xcode/UserData/Provisioning Profiles
SIGN_IDENTITY ?= $(shell Signing/identity-for-team.sh $(TEAM_ID))
PROFILE ?= $(shell Signing/profile-for-app.sh "$(TEAM_ID)" "$(BUNDLE_ID)" "$(PROFILES_FOLDER)")
APP_FOLDER ?= $(HOME)/Applications
BIN_FOLDER ?= $(HOME)/.local/bin

APP = build/safeKey.app
FILL_IDS = sed -e 's/TEAM_ID/$(TEAM_ID)/g' -e 's/BUNDLE_ID/$(BUNDLE_ID)/g'

.PHONY: app test lint verify install clean

app:
	@test -n "$(TEAM_ID)" -a -n "$(BUNDLE_ID)" || { echo "set TEAM_ID and BUNDLE_ID, on the command line or in Signing/local.mk"; exit 1; }
	@test -n "$(PROFILE)" || { echo "no valid macOS provisioning profile for $(TEAM_ID).$(BUNDLE_ID) in $(PROFILES_FOLDER)"; exit 1; }
	@test -n "$(SIGN_IDENTITY)" || { echo "no Apple Development certificate for team $(TEAM_ID)"; exit 1; }
	@echo "profile: $(PROFILE)"
	swift build -c release
	rm -rf $(APP) && mkdir -p $(APP)/Contents/MacOS
	cp .build/release/safeKey $(APP)/Contents/MacOS/safeKey
	$(FILL_IDS) Signing/Info.plist > $(APP)/Contents/Info.plist
	cp "$(PROFILE)" $(APP)/Contents/embedded.provisionprofile
	$(FILL_IDS) Signing/safeKey.entitlements > build/safeKey.entitlements
	codesign --force --options runtime --sign "$(SIGN_IDENTITY)" --entitlements build/safeKey.entitlements $(APP)

test: app
	swift test

lint:
	swift format lint --strict --recursive Sources Tests Package.swift
	@! grep -rnE '^[[:space:]]*(//|/\*)' Sources Tests || { echo "comments are not allowed in Sources and Tests"; exit 1; }

verify: app
	Signing/verify.sh $(APP)/Contents/MacOS/safeKey

install: app
	mkdir -p "$(APP_FOLDER)" "$(BIN_FOLDER)"
	rm -rf "$(APP_FOLDER)/safeKey.app"
	cp -R $(APP) "$(APP_FOLDER)/safeKey.app"
	ln -sf "$(APP_FOLDER)/safeKey.app/Contents/MacOS/safeKey" "$(BIN_FOLDER)/safeKey"

clean:
	rm -rf build .build
