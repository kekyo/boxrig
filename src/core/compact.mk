# The Arduino source package and compact core archive use the same implementation.
COMPACT_CORE_SOURCES := $(addprefix src/core/,compact.c compact_vector.c codec.c encoding.c \
	io.c log_controls.c parser.c printable_vector.c utf8.c)
