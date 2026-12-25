# Both CPU slices belong to the same macOS library in the XCFramework.
MAC_SDK := $(BUILD_DIR)/macos-sdk
MAC_XCFRAMEWORK := $(MAC_SDK)/Boxrig.xcframework
MAC_SLICES := $(addprefix $(BUILD_DIR)/slices/,arm64 x86_64)
MAC_OBJECTS := $(CORE_OBJECTS) $(UTF8PROC_OBJECT) $(ZLIB_OBJECTS) $(LIBPNG_OBJECTS) \
	$(UI_OBJECTS) $(SESSION_OBJECTS) $(POSIX_OBJECTS) $(CG_OBJECTS) $(BUILD_DIR)/macos/view.o

.PHONY: macos-archive macos-sdk test-macos-sdk macos-package $(MAC_SLICES)
macos-archive: $(BUILD_DIR)/combined/libboxrig.a
# Different components have identically named members such as view.o.
# Prefix each member with its source directory before archiving.
$(BUILD_DIR)/combined/libboxrig.a: $(MAC_OBJECTS) packaging/macos/rules.mk $(BOXRIG_CONFIG_STAMP)
	@mkdir -p $(@D)
	@set -e; set --; for obj in $(MAC_OBJECTS); do \
		dir=$${obj%/*}; file="$(@D)/$${dir##*/}-$${obj##*/}"; \
		cp "$$obj" "$$file"; set -- "$$@" "$$file"; \
	done; $(RM) $@; $(AR) rcs $@ "$$@"

$(MAC_SLICES):
	$(MAKE) BUILD_DIR=$@ CFLAGS="$(CFLAGS) -arch $(@F)" macos-archive

macos-sdk: LICENSE_INSTALL_DIR := $(MAC_SDK)/licenses
macos-sdk: $(MAC_SLICES) $(SDK_CONFIG) install-common-licenses
	$(RM) -r $(MAC_XCFRAMEWORK) $(BUILD_DIR)/slices/include
	mkdir -p $(BUILD_DIR)/slices/include/boxrig/ui
	cp $(CORE_SDK_HEADERS) $(filter-out include/boxrig/ui/%.h $(CORE_PUBLIC_HEADERS),$(MAC_HEADERS)) $(BUILD_DIR)/slices/include/boxrig/
	cp include/boxrig/ui/*.h $(BUILD_DIR)/slices/include/boxrig/ui/
	xcrun lipo -create $(addsuffix /combined/libboxrig.a,$(MAC_SLICES)) -output $(BUILD_DIR)/slices/libboxrig.a
	xcodebuild -create-xcframework -library $(abspath $(BUILD_DIR)/slices/libboxrig.a) \
		-headers $(abspath $(BUILD_DIR)/slices/include) -output $(abspath $(MAC_XCFRAMEWORK))

test-macos-sdk: macos-sdk
	bash tests/macos/sdk.sh $(MAC_XCFRAMEWORK)

macos-package: macos-sdk $(MAC_EXAMPLE) $(POSIX_EMITTER_BINARY)
	$(RM) -r $(MAC_SDK)/boxrig_term.app $(BUILD_DIR)/boxrig-macos.zip
	cp -R $(MAC_APP) $(MAC_SDK)/
	cp $(POSIX_EMITTER_BINARY) $(MAC_SDK)/
	codesign --verify --strict $(MAC_SDK)/boxrig_term.app
	ditto -c -k --keepParent $(MAC_SDK) $(BUILD_DIR)/boxrig-macos.zip
