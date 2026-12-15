cmake_minimum_required(VERSION 3.16)
get_filename_component(environment "${CMAKE_BINARY_DIR}" NAME)
if(environment STREQUAL "uart" OR environment STREQUAL "wifi")
    set(BOXRIG_VT ON)
endif()
list(APPEND EXTRA_COMPONENT_DIRS
    "${CMAKE_CURRENT_SOURCE_DIR}/../../packaging/espidf/boxrig"
    "${CMAKE_CURRENT_SOURCE_DIR}/.pio/libdeps/${environment}/LovyanGFX")
include($ENV{IDF_PATH}/tools/cmake/project.cmake)
project(boxrig_display)
