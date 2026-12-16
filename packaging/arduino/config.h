/* boxrig - Under MIT. One set of switches for the sketch and all C/C++ sources. */
#pragma once

#ifndef BOXRIG_VT
/** Use the Unicode VT core instead of the compact serial log. */
#define BOXRIG_VT 0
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
#define BOXRIG_FEATURE_KITTY_GRAPHICS 0
#include "features.h"

/* A C++-only build flag must not silently select a different C layout. */
#if BOXRIG_VT
#define boxrig_terminal_create boxrig_terminal_create_vt
#else
#define boxrig_terminal_create boxrig_terminal_create_compact
#endif
