IME_SOURCES := src/ime/client.c src/ime/detect.c src/ibus/client.c src/fcitx5/client.c src/fcitx4/client.c src/fcitx4/connection.c src/ime/source.c src/ime/preedit.c
IME_HEADERS := src/fcitx4/connection.h include/boxrig/ime.h src/ime/client.h src/ime/client_private.h src/ime/source.h src/ime/preedit.h
IME_OBJECTS := $(BUILD_DIR)/ime/client.o $(BUILD_DIR)/ime/detect.o $(BUILD_DIR)/ime/ibus.o $(BUILD_DIR)/ime/fcitx5.o $(BUILD_DIR)/ime/fcitx4.o $(BUILD_DIR)/ime/fcitx4_connection.o $(BUILD_DIR)/ime/source.o $(BUILD_DIR)/ime/preedit.o

$(BUILD_DIR)/ime:
	mkdir -p $@

$(BUILD_DIR)/ime/client.o: src/ime/client.c $(IME_HEADERS) src/ime/rules.mk src/build-config.mk | $(BUILD_DIR)/ime
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(IBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/ime/detect.o: src/ime/detect.c $(IME_HEADERS) src/ime/rules.mk src/build-config.mk | $(BUILD_DIR)/ime
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(IBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/ime/fcitx5.o: src/fcitx5/client.c $(IME_HEADERS) src/ime/rules.mk src/build-config.mk | $(BUILD_DIR)/ime
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(IBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/ime/fcitx4.o: src/fcitx4/client.c $(IME_HEADERS) src/ime/rules.mk src/build-config.mk | $(BUILD_DIR)/ime
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(IBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/ime/fcitx4_connection.o: src/fcitx4/connection.c $(IME_HEADERS) src/ime/rules.mk src/build-config.mk | $(BUILD_DIR)/ime
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) $(IBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/ime/ibus.o: src/ibus/client.c $(IME_HEADERS) src/ime/rules.mk src/build-config.mk | $(BUILD_DIR)/ime
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(IBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/ime/source.o: src/ime/source.c $(IME_HEADERS) src/ime/rules.mk src/build-config.mk | $(BUILD_DIR)/ime
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(IBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/ime/preedit.o: src/ime/preedit.c $(IME_HEADERS) src/ime/rules.mk src/build-config.mk | $(BUILD_DIR)/ime
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@
