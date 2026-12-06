include tests/environment.mk

# Shared drivers and instrumented objects are prerequisites of the feature suites.
include tests/performance/phase_probe.mk
include tests/performance/text.mk
include tests/frontend/fixtures.mk
include tests/session.mk
include tests/terminal.mk
include tests/win32/fixtures.mk
include tests/frontend/probes.mk

include tests/rendering.mk
include tests/p2/rules.mk
include tests/packages.mk
include tests/build.mk
include tests/gtk/rendering.mk
include tests/win32/d3d11.mk
include tests/win32/presentation.mk
include tests/animation.mk
include tests/scrollbar.mk
include tests/frontend/interaction.mk
include tests/links.mk
include tests/selection.mk
include tests/terminal-io.mk
include tests/graphics.mk
include tests/ime/ibus.mk
include tests/notification/rules.mk
include tests/background-effects.mk
include tests/gtk/accessibility.mk
include tests/geometry.mk

include tests/performance/annotations.mk
include tests/performance/rendering.mk
include tests/performance/recognition.mk
include tests/performance/plan18.mk
include tests/performance/replay.mk
include tests/ime/fcitx.mk
include tests/headers/rules.mk
include tests/x11/transfer.mk
include tests/wayland/transfer.mk
include tests/win32/transfer.mk
include tests/gtk/transfer.mk

# Expand the full suite's prerequisites after all individual drivers are defined.
include tests/suite.mk
