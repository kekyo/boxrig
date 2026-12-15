# boxrig - Under MIT. One core and one matching set of public headers.
get_filename_component(root "${CMAKE_CURRENT_LIST_DIR}/../../.." ABSOLUTE)
set(core codec.c encoding.c io.c parser.c printable_vector.c utf8.c)
set(features BOXRIG_FEATURE_ENCODING_HOOKS=0)
if(BOXRIG_VT)
    list(APPEND core clock.c dcs.c disabled.c history.c input.c interpreter.c
        notification.c regex.c screen.c terminal.c text.c unicode.c)
    list(APPEND features BOXRIG_FEATURE_TEXT_MONITOR=0 BOXRIG_FEATURE_TEXT_RECOGNIZER=0
        BOXRIG_FEATURE_HISTORY_DEFLATE=0 BOXRIG_FEATURE_KITTY_GRAPHICS=0 BOXRIG_FEATURE_CHECKPOINT=0)
    if(BOXRIG_LGFX_SCROLLBACK)
        list(APPEND features BOXRIG_LGFX_SCROLLBACK=1)
    endif()
    if(BOXRIG_LGFX_SELECTION)
        list(APPEND features BOXRIG_LGFX_SELECTION=1)
    endif()
    set(unicode "${root}/deps/utf8proc/utf8proc.c")
else()
    list(APPEND core compact.c compact_vector.c log_controls.c)
    list(APPEND features BOXRIG_FEATURE_COMPACT_CELLS=1 BOXRIG_FEATURE_LOG_CURSOR=1)
endif()
list(TRANSFORM core PREPEND "${root}/src/core/")
idf_component_register(SRCS ${core} ${unicode} "${root}/src/lovyangfx/boxrig.cpp"
    INCLUDE_DIRS "${root}/include" "${root}/src/lovyangfx"
    REQUIRES LovyanGFX)
target_compile_definitions(${COMPONENT_LIB} PUBLIC ${features})
if(BOXRIG_VT)
    target_include_directories(${COMPONENT_LIB} PRIVATE "${root}/deps/utf8proc")
    target_compile_definitions(${COMPONENT_LIB} PRIVATE UTF8PROC_STATIC)
endif()
