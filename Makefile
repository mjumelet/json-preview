APP_NAME = JSONPreview
BUILD_DIR = build
INSTALL_DIR = /Applications

# Set your Apple Developer Team ID for code signing
# Find it at: https://developer.apple.com/account → Membership Details
# Or in Xcode: project settings → Signing & Capabilities → Team
DEVELOPMENT_TEAM ?=

.PHONY: setup generate build install clean

setup:
	@which xcodegen > /dev/null 2>&1 || (echo "Installing XcodeGen..." && brew install xcodegen)
	xcodegen generate

generate:
	xcodegen generate

build: generate
	xcodebuild \
		-project $(APP_NAME).xcodeproj \
		-target $(APP_NAME) \
		-configuration Release \
		SYMROOT=$(CURDIR)/$(BUILD_DIR) \
		$(if $(DEVELOPMENT_TEAM),DEVELOPMENT_TEAM=$(DEVELOPMENT_TEAM),) \
		CODE_SIGNING_ALLOWED=YES \
		build

install: build
	@echo "Installing $(APP_NAME) to $(INSTALL_DIR)..."
	rm -rf "$(INSTALL_DIR)/$(APP_NAME).app"
	cp -R "$(BUILD_DIR)/Release/$(APP_NAME).app" "$(INSTALL_DIR)/$(APP_NAME).app"
	@echo "Opening app to register extension..."
	open "$(INSTALL_DIR)/$(APP_NAME).app"
	@echo "Resetting Quick Look cache..."
	qlmanage -r cache 2>/dev/null || true
	qlmanage -r 2>/dev/null || true
	@echo "Enabling extension..."
	pluginkit -e use -i com.mauricejumelet.JSONPreview.PreviewExtension 2>/dev/null || true
	@echo "Done. Try: qlmanage -p test.json"

clean:
	rm -rf $(BUILD_DIR)
	rm -rf $(APP_NAME).xcodeproj
