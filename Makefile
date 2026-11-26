APP_NAME = IsMarketOpen
APP_BUNDLE = $(APP_NAME).app

.PHONY: build bundle run clean

build:
	swift build -c release

bundle: build
	@rm -rf $(APP_BUNDLE)
	@mkdir -p $(APP_BUNDLE)/Contents/MacOS
	@mkdir -p $(APP_BUNDLE)/Contents/Resources
	@cp .build/release/$(APP_NAME) $(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)
	@cp Resources/Info.plist $(APP_BUNDLE)/Contents/Info.plist
	@cp Resources/AppIcon.icns $(APP_BUNDLE)/Contents/Resources/AppIcon.icns
	@codesign --force --sign - $(APP_BUNDLE)
	@echo "✓ $(APP_BUNDLE) assembled"

run: bundle
	@executable="$$(pwd -P)/$(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)"; \
	pgrep -u "$$(id -u)" -x "$(APP_NAME)" | while IFS= read -r pid; do \
		if [ "$$(ps -ww -p "$$pid" -o comm=)" = "$$executable" ]; then \
			kill "$$pid" 2>/dev/null || true; \
		fi; \
	done
	@sleep 0.3
	open -n "$(APP_BUNDLE)"

clean:
	rm -rf .build $(APP_BUNDLE)
