/* Minimal Arduino stream for host-side rendering tests. */
#pragma once
#ifndef ARDUINO
#error "This test builds the native API without Arduino"
#endif
#include <stddef.h>
#include <stdint.h>
#include <string.h>
class Print {
public:
    virtual ~Print() = default;
    virtual size_t write(uint8_t) = 0;
    virtual size_t write(const uint8_t *, size_t) = 0;
    size_t write(const char *s) { return write(reinterpret_cast<const uint8_t *>(s), strlen(s)); }
    size_t print(const char *s) { return write(s); }
};
