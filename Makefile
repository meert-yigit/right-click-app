PROJECT := NewFile.xcodeproj
SCHEME := NewFile
BUILD_DIR := build
APP_NAME := NewFile.app
BUILT_APP := $(BUILD_DIR)/Build/Products/Release/$(APP_NAME)
INSTALL_APP := /Applications/$(APP_NAME)
DMG_NAME := NewFile.dmg
DMG_STAGING := $(BUILD_DIR)/dmg-staging
PLUGIN_BUNDLE_ID := com.appleecosystemfree.rightclick.FinderExtension
LSREGISTER := /System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister

TEAM_ARGS := $(if $(TEAM_ID),DEVELOPMENT_TEAM=$(TEAM_ID),)

.PHONY: generate build test dmg install uninstall clean

generate:
	xcodegen generate

build: generate
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Release -derivedDataPath $(BUILD_DIR) $(TEAM_ARGS) build

test: generate
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Debug $(TEAM_ARGS) test

dmg: build
	rm -rf "$(DMG_STAGING)" "$(DMG_NAME)"
	mkdir -p "$(DMG_STAGING)"
	cp -R "$(BUILT_APP)" "$(DMG_STAGING)/$(APP_NAME)"
	ln -s /Applications "$(DMG_STAGING)/Applications"
	hdiutil create -volname "New File" -srcfolder "$(DMG_STAGING)" -ov -format UDZO "$(DMG_NAME)"
	rm -rf "$(DMG_STAGING)"
	hdiutil verify "$(DMG_NAME)"

install: build
	-pkill -x NewFile 2>/dev/null || true
	-pkill -x FinderExtension 2>/dev/null || true
	rm -rf "$(INSTALL_APP)"
	cp -R "$(BUILT_APP)" "$(INSTALL_APP)"
	"$(LSREGISTER)" -f "$(INSTALL_APP)"
	pluginkit -a "$(INSTALL_APP)/Contents/PlugIns/FinderExtension.appex"
	pluginkit -e use -i "$(PLUGIN_BUNDLE_ID)"
	open -a "$(INSTALL_APP)"

uninstall:
	-pkill -x NewFile 2>/dev/null || true
	-pkill -x FinderExtension 2>/dev/null || true
	-pluginkit -e ignore -i "$(PLUGIN_BUNDLE_ID)" 2>/dev/null || true
	-pluginkit -r "$(INSTALL_APP)/Contents/PlugIns/FinderExtension.appex" 2>/dev/null || true
	rm -rf "$(INSTALL_APP)"

clean:
	rm -rf $(BUILD_DIR)
