/* boxrig - Under MIT. */
#include <dlfcn.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <notcurses/notcurses.h>

static uint64_t nanoseconds(clockid_t clock)
{
    struct timespec ts;
    if (clock_gettime(clock, &ts) != 0) {
        perror("part clock");
        exit(EXIT_FAILURE);
    }
    return (uint64_t)ts.tv_sec * UINT64_C(1000000000) + ts.tv_nsec;
}

/* notcurses-demo 3.0.7 resets its counters with NULL before the first
 * part, then saves the counters after each part. Sample boxrig from the
 * demo process so no instrumentation is needed on the rendering path. */
void notcurses_stats_reset(struct notcurses *nc, ncstats *stats)
{
    static void (*reset)(struct notcurses *, ncstats *);
    static clockid_t terminal_clock;
    static uint64_t last_wall, last_cpu;
    if (reset == NULL) {
        const char *pid = getenv("BOXRIG_PARTS_PID");
        void *symbol = dlsym(RTLD_NEXT, "notcurses_stats_reset");
        if (symbol == NULL || sizeof(symbol) != sizeof(reset) || pid == NULL ||
            clock_getcpuclockid((pid_t)strtol(pid, NULL, 10), &terminal_clock) != 0) {
            fputs("cannot initialize notcurses part measurement\n", stderr);
            exit(EXIT_FAILURE);
        }
        memcpy(&reset, &symbol, sizeof(reset));
    }
    reset(nc, stats);
    uint64_t wall = nanoseconds(CLOCK_MONOTONIC);
    uint64_t cpu = nanoseconds(terminal_clock);
    if (stats != NULL && dprintf(3, "%" PRIu64 "\t%" PRIu64 "\t%" PRIu64
            "\t%" PRIu64 "\t%" PRIu64 "\t%" PRIu64 "\t%" PRIu64 "\t%" PRIu64 "\n",
            wall - last_wall, cpu - last_cpu, stats->renders, stats->raster_bytes,
            stats->writeout_ns, stats->failed_renders, stats->failed_writeouts,
            stats->input_errors) < 0) {
        perror("part samples");
        exit(EXIT_FAILURE);
    }
    last_wall = wall;
    last_cpu = cpu;
}
