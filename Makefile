NAME      := NSClock
BUILD     := build
SAVER     := $(BUILD)/$(NAME).saver
SOURCES   := $(wildcard Sources/*.swift)
SWIFTC    := xcrun swiftc
FLAGS     := -O -swift-version 5 -module-name StationClock -parse-as-library
FRAMEWORKS := -framework ScreenSaver -framework AppKit
MIN_OS    := 13.0
INSTALL_DIR := $(HOME)/Library/Screen\ Savers

.PHONY: all install uninstall snapshots preview clean

all: $(SAVER)

$(SAVER): $(SOURCES) Resources/Info.plist $(BUILD)/thumbnail.png
	rm -rf $(SAVER)
	mkdir -p $(SAVER)/Contents/MacOS $(SAVER)/Contents/Resources
	$(SWIFTC) $(FLAGS) -target arm64-apple-macos$(MIN_OS)  -emit-library -o $(BUILD)/$(NAME)-arm64  $(SOURCES) $(FRAMEWORKS)
	$(SWIFTC) $(FLAGS) -target x86_64-apple-macos$(MIN_OS) -emit-library -o $(BUILD)/$(NAME)-x86_64 $(SOURCES) $(FRAMEWORKS)
	lipo -create -output $(SAVER)/Contents/MacOS/$(NAME) $(BUILD)/$(NAME)-arm64 $(BUILD)/$(NAME)-x86_64
	cp Resources/Info.plist $(SAVER)/Contents/Info.plist
	cp $(BUILD)/thumbnail.png $(BUILD)/thumbnail@2x.png $(SAVER)/Contents/Resources/
	codesign --force --sign - $(SAVER)

$(BUILD)/snapshot: Sources/ClockRenderer.swift Sources/ClockTime.swift Tools/snapshot/main.swift
	mkdir -p $(BUILD)
	$(SWIFTC) -O -swift-version 5 -o $@ $^

$(BUILD)/thumbnail.png: $(BUILD)/snapshot
	$(BUILD)/snapshot $(BUILD)/thumbnail.png 320 200 10:08:20
	$(BUILD)/snapshot $(BUILD)/thumbnail@2x.png 640 400 10:08:20

snapshots: $(BUILD)/snapshot
	$(BUILD)/snapshot $(BUILD)/frame.png 1600 1000 17:08:52
	$(BUILD)/snapshot $(BUILD)/frameless.png 1600 1000 17:08:52 noframe
	$(BUILD)/snapshot $(BUILD)/inverted.png 1600 1000 17:08:52 noframe inverted
	$(BUILD)/snapshot $(BUILD)/frame-inverted.png 1600 1000 17:08:52 inverted

$(BUILD)/preview: Tools/preview/main.swift
	mkdir -p $(BUILD)
	$(SWIFTC) -O -swift-version 5 -o $@ $^ -framework ScreenSaver -framework AppKit

# Run the built screen saver in a normal window (screenshot-able). ⌘, = Options.
preview: $(SAVER) $(BUILD)/preview
	$(BUILD)/preview $(SAVER) &

install: $(SAVER)
	mkdir -p $(INSTALL_DIR)
	rm -rf $(INSTALL_DIR)/$(NAME).saver
	cp -R $(SAVER) $(INSTALL_DIR)/
	@killall legacyScreenSaver legacyScreenSaver-x86_64 2>/dev/null || true
	@echo "Quit and reopen System Settings to see the new version."
	@echo "Installed. Pick 'NSClock' in System Settings → Screen Saver."

uninstall:
	rm -rf $(INSTALL_DIR)/$(NAME).saver

clean:
	rm -rf $(BUILD)
