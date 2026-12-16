/* boxrig - Under MIT. Generate the read-only SD test input on the host. */
#include <cassert>
#include <cstdio>
#include <cstring>
#include "../../examples/esp_wrover_notcurses/sd_probe.h"

static void sample(FILE *file)
{
    for (uint32_t i = 0; i < 524288; ++i) {
        for (int shift = 0; shift < 32; shift += 8) assert(fputc(int(i >> shift) & 255, file) != EOF);
        for (int shift = 0; shift < 32; shift += 8) assert(fputc(int(~i >> shift) & 255, file) != EOF);
    }
    assert(!fflush(file));
}

int main(int argc, char **argv)
{
    if (argc == 2 && !strcmp(argv[1], "--sample")) {
        sample(stdout);
        return 0;
    }
    FILE *file = tmpfile();
    assert(file);
    static uint64_t time;
    const auto clock_us = [] { return time += 25; };
    SdProbe probe;
    assert(!probe.read_next(file, clock_us)); // Empty card file.
    assert(probe.sequential.reads == 0);
    rewind(file);
    sample(file);
    rewind(file);
    while (!probe.complete()) assert(probe.read_next(file, clock_us));
    assert(probe.sequential.reads == 1024 && probe.sequential.total_us == 25600);
    assert(probe.random.reads == 4096 && probe.random.max_us == 25);
    assert(probe.random.total_us == 102400);
    // A successful read at the wrong offset is still an error.
    rewind(file);
    SdProbe misplaced;
    assert(!fseek(file, 8, SEEK_SET));
    assert(!misplaced.read_next(file, clock_us));
    assert(misplaced.sequential.reads == 0);
    // A file full of zeros has the right length but no valid records.
    rewind(file);
    for (int i = 0; i < 4194304; ++i) assert(fputc(0, file) != EOF);
    rewind(file);
    probe.random = {};
    assert(!probe.read_next(file, clock_us) && !probe.random.reads);
    fclose(file);
    puts("PASS sequential and scattered SD reads, timing, EOF, wrong offset and bad data");
}
