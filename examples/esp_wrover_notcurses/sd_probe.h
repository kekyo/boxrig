/* boxrig - Under MIT. Timed, verified reads from an existing BOXRIG.BIN. */
#pragma once
#include <cstdint>
#include <cstdio>

struct ReadStats {
    uint32_t reads = 0;
    uint64_t total_us = 0;
    uint64_t max_us = 0;
};

struct SdProbe {
    ReadStats sequential, random;

    bool complete() const { return random.reads == 4096; }

    // Interleave one operation with each TCP receive. Time only file I/O,
    // including seeks, and check the contents before crediting a read.
    bool read_next(FILE *file, uint64_t (*now_us)()) {
        if (complete()) return true;
        const bool scattered = sequential.reads == 1024;
        auto &stats = scattered ? random : sequential;
        const size_t count = scattered ? 8 : 4096;
        // The odd stride visits different 8-byte records in the 4 MiB file.
        const uint32_t first = scattered ? (stats.reads * 40503u + 11) % 524288 :
                                           stats.reads * 512;
        static uint8_t bytes[4096];
        const auto start = now_us();
        if (scattered && fseek(file, long(first * 8), SEEK_SET)) return false;
        if (fread(bytes, 1, count, file) != count) return false;
        const auto elapsed = now_us() - start;
        // Each record holds its little-endian index and its complement.
        for (size_t i = 0; i < count; i += 8) {
            const uint32_t index = first + i / 8;
            for (int j = 0; j < 4; ++j) {
                if (bytes[i+j] != uint8_t(index >> (8*j)) ||
                    bytes[i+j+4] != uint8_t(~index >> (8*j))) return false;
            }
        }
        ++stats.reads;
        stats.total_us += elapsed;
        if (elapsed > stats.max_us) stats.max_us = elapsed;
        return true;
    }
};
