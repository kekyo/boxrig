/* boxrig - Under MIT. Stop-and-wait framing for a transparent duplex UART.
 * BR, command, sequence, little-endian length, FNV-1a over prefix and payload.
 * S starts a fresh terminal, D carries PTY output, V also samples LCD pixels,
 * F finishes the input. A acknowledges with terminal replies, E aborts the run.
 */
#ifndef BOXRIG_EXAMPLE_LINK_H
#define BOXRIG_EXAMPLE_LINK_H
#include <stdint.h>
#include <stddef.h>

enum { BR_HEADER = 10, BR_PACKET = 4096, BR_REPLY = 16384, BR_BAUD = 2000000 };

static inline uint32_t br_hash(uint32_t hash, const uint8_t *data, size_t length)
{
    for (size_t i = 0; i < length; ++i) hash = (hash ^ data[i]) * 16777619u;
    return hash;
}

static inline void br_store(uint8_t *p, uint32_t n)
{
    for (unsigned i = 0; i < 4; ++i) p[i] = (uint8_t)(n >> (i*8));
}

static inline uint32_t br_load(const uint8_t *p)
{
    return p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}

static inline size_t br_length(const uint8_t *header)
{
    return header[4] | ((size_t)header[5] << 8);
}

static inline uint32_t br_checksum(const uint8_t *header, const uint8_t *data)
{
    return br_hash(br_hash(2166136261u, header, 6), data, br_length(header));
}

static inline void br_header(uint8_t *header, uint8_t kind, uint8_t sequence,
    const uint8_t *data, size_t length)
{
    header[0] = 'B';
    header[1] = 'R';
    header[2] = kind;
    header[3] = sequence;
    header[4] = (uint8_t)length;
    header[5] = (uint8_t)(length >> 8);
    br_store(header + 6, br_checksum(header, data));
}

// The caller must check the payload limit before accepting bytes.
static inline int br_valid(const uint8_t *header, const uint8_t *data)
{
    return header[0] == 'B' && header[1] == 'R' && br_checksum(header, data) == br_load(header + 6);
}
#endif
