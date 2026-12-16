# Keep the shared C demo separate from PlatformIO's C++ main component.
idf_component_register(SRCS "../../../esp_wrover_kit/demo.c"
    INCLUDE_DIRS "../../../esp_wrover_kit")
