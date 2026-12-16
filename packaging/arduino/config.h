/* boxrig - Under MIT. One set of switches for the sketch and all C/C++ sources. */
#pragma once

#ifndef BOXRIG_VT
/** Use the Unicode VT core instead of the compact serial log. */
#define BOXRIG_VT 0
#endif
#ifndef BOXRIG_KITTY_GRAPHICS
/** Decode and display Kitty images on the VT screen. */
#define BOXRIG_KITTY_GRAPHICS 0
#endif
#if BOXRIG_KITTY_GRAPHICS && !BOXRIG_VT
#error "BOXRIG_KITTY_GRAPHICS requires BOXRIG_VT"
#endif
#if (BOXRIG_LGFX_SCROLLBACK || BOXRIG_LGFX_SELECTION) && !BOXRIG_VT
#error "Scrollback and selection require BOXRIG_VT"
#endif
#if defined(BOXRIG_LGFX_KITTY_GRAPHICS) && BOXRIG_LGFX_KITTY_GRAPHICS != BOXRIG_KITTY_GRAPHICS
#error "Use BOXRIG_KITTY_GRAPHICS for both the core and the renderer"
#endif
#ifndef BOXRIG_LGFX_KITTY_GRAPHICS
#define BOXRIG_LGFX_KITTY_GRAPHICS BOXRIG_KITTY_GRAPHICS
#endif

#if BOXRIG_VT
#define BOXRIG_FEATURE_COMPACT_CELLS 0
#else
#define BOXRIG_FEATURE_COMPACT_CELLS 1
#define BOXRIG_FEATURE_LOG_CURSOR 1
#endif
#define BOXRIG_FEATURE_EXTENDED_VT BOXRIG_VT
#define BOXRIG_FEATURE_ENCODING_HOOKS 0
#define BOXRIG_FEATURE_TEXT_MONITOR 0
#define BOXRIG_FEATURE_TEXT_RECOGNIZER 0
#define BOXRIG_FEATURE_HISTORY_DEFLATE 0
#define BOXRIG_FEATURE_CHECKPOINT 0
#define BOXRIG_FEATURE_KITTY_GRAPHICS BOXRIG_KITTY_GRAPHICS
#include "features.h"

/* A C++-only build flag must not silently select a different C layout. */
#if BOXRIG_KITTY_GRAPHICS
#define boxrig_terminal_create boxrig_terminal_create_graphics
#elif BOXRIG_VT
#define boxrig_terminal_create boxrig_terminal_create_vt
#else
#define boxrig_terminal_create boxrig_terminal_create_compact
#endif
