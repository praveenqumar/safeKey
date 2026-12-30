-include Signing/local.mk

PROFILES_FOLDER ?= $(HOME)/Library/Developer/Xcode/UserData/Provisioning Profiles
SIGN_IDENTITY ?= $(shell Signing/identity-for-team.sh $(TEAM_ID))
PROFILE ?= $(shell Signing/profile-for-app.sh "$(TEAM_ID)" "$(BUNDLE_ID)" "$(PROFILES_FOLDER)")
APP_FOLDER ?= $(HOME)/Applications
BIN_FOLDER ?= $(HOME)/.local/bin

APP = build/safeKey.app
FILL_IDS = sed -e 's/TEAM_ID/$(TEAM_ID)/g' -e 's/BUNDLE_ID/$(BUNDLE_ID)/g'

.PHONY: app test lint verify install release clean

app:
	@test -n "$(TEAM_ID)" -a -n "$(BUNDLE_ID)" || { echo "set TEAM_ID and BUNDLE_ID, on the command line or in Signing/local.mk"; exit 1; }
	@test -n "$(PROFILE)" || { echo "no valid macOS provisioning profile for $(TEAM_ID).$(BUNDLE_ID) in $(PROFILES_FOLDER)"; exit 1; }
	@test -n "$(SIGN_IDENTITY)" || { echo "no Apple Development certificate for team $(TEAM_ID)"; exit 1; }
	@echo "profile: $(PROFILE)"
	swift build -c release
	rm -rf $(APP) && mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp .build/release/safeKey $(APP)/Contents/MacOS/safeKey
	cp skills/safekey/SKILL.md $(APP)/Contents/Resources/SKILL.md
	$(FILL_IDS) Signing/Info.plist > $(APP)/Contents/Info.plist
	cp "$(PROFILE)" $(APP)/Contents/embedded.provisionprofile
	$(FILL_IDS) Signing/safeKey.entitlements > build/safeKey.entitlements
	codesign --force --options runtime $(CODESIGN_FLAGS) --sign "$(SIGN_IDENTITY)" --entitlements build/safeKey.entitlements $(APP)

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
	completions/install.sh

RELEASE_IDENTITY ?= $(shell security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application: [^"]*($(TEAM_ID))\)".*/\1/p' | head -1)
NOTARY_KEYCHAIN_PROFILE ?= safeKey-notary
RELEASE_ZIP = build/safeKey.zip
RELEASE_FOLDER = build/release

release: SIGN_IDENTITY = $(RELEASE_IDENTITY)
release: PROFILE = $(RELEASE_PROFILE)
release: CODESIGN_FLAGS = --timestamp
release: app
	ditto -c -k --keepParent $(APP) $(RELEASE_ZIP)
	xcrun notarytool submit $(RELEASE_ZIP) --keychain-profile "$(NOTARY_KEYCHAIN_PROFILE)" --wait
	xcrun stapler staple $(APP)
	rm -rf $(RELEASE_FOLDER) $(RELEASE_ZIP) && mkdir -p $(RELEASE_FOLDER)/completions
	ditto $(APP) $(RELEASE_FOLDER)/safeKey.app
	cp completions/_safeKey completions/safeKey.bash completions/safeKey.fish $(RELEASE_FOLDER)/completions/
	ditto -c -k $(RELEASE_FOLDER) $(RELEASE_ZIP)
	spctl --assess --type execute --verbose $(APP)
	@echo "release: $(RELEASE_ZIP)"

clean:
	rm -rf build .build
