TEAM_ID ?= W695QNAL52
BUNDLE_ID ?= in.smartjoules.safekey
SIGN_IDENTITY ?= $(shell Signing/identity-for-team.sh $(TEAM_ID))
PROFILES_FOLDER ?= $(HOME)/Library/Developer/Xcode/UserData/Provisioning Profiles
PROFILE ?= $(shell grep -la "<string>OSX</string>" "$(PROFILES_FOLDER)"/* 2>/dev/null | head -1)
APP_FOLDER ?= $(HOME)/Applications
BIN_FOLDER ?= $(HOME)/.local/bin

APP = build/safeKey.app
FILL_IDS = sed -e 's/TEAM_ID/$(TEAM_ID)/g' -e 's/BUNDLE_ID/$(BUNDLE_ID)/g'

.PHONY: app test install clean

app:
	@test -n "$(PROFILE)" || { echo "no macOS provisioning profile in $(PROFILES_FOLDER)"; exit 1; }
	@test -n "$(SIGN_IDENTITY)" || { echo "no Apple Development certificate for team $(TEAM_ID)"; exit 1; }
	swift build -c release
	rm -rf $(APP) && mkdir -p $(APP)/Contents/MacOS
	cp .build/release/safeKey $(APP)/Contents/MacOS/safeKey
	$(FILL_IDS) Signing/Info.plist > $(APP)/Contents/Info.plist
	cp "$(PROFILE)" $(APP)/Contents/embedded.provisionprofile
	$(FILL_IDS) Signing/safeKey.entitlements > build/safeKey.entitlements
	codesign --force --options runtime --sign "$(SIGN_IDENTITY)" --entitlements build/safeKey.entitlements $(APP)

test: app
	swift test

install: app
	mkdir -p "$(APP_FOLDER)" "$(BIN_FOLDER)"
	rm -rf "$(APP_FOLDER)/safeKey.app"
	cp -R $(APP) "$(APP_FOLDER)/safeKey.app"
	ln -sf "$(APP_FOLDER)/safeKey.app/Contents/MacOS/safeKey" "$(BIN_FOLDER)/safeKey"

clean:
	rm -rf build .build
