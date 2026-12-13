/* boxrig - Under MIT. Linux PTY relay. Only the board interprets the byte stream. */
#define _DEFAULT_SOURCE
#include "link.h"
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <pty.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <termios.h>
#include <unistd.h>

static void fail(const char *what)
{
    perror(what);
    exit(EXIT_FAILURE);
}

static void transfer(int fd, uint8_t *p, size_t n, int writing)
{
    while (n) {
        struct pollfd event = {fd, writing ? POLLOUT : POLLIN, 0};
        int rc = poll(&event, 1, 5000);
        if (rc < 0 && errno == EINTR) continue;
        if (!rc) errno = ETIMEDOUT;
        if (rc <= 0) fail("relay timeout or disconnected device");
        ssize_t done = writing ? write(fd, p, n) : read(fd, p, n);
        if (done < 0 && (errno == EINTR || errno == EAGAIN)) continue;
        if (!done) errno = EIO;
        if (done <= 0) fail(writing ? "write" : "read");
        p += done;
        n -= (size_t)done;
    }
}

static int connect_board(const char *port)
{
    int fd = open(port, O_RDWR | O_NOCTTY | O_NONBLOCK | O_CLOEXEC);
    if (fd < 0) fail(port);
    struct termios mode;
    if (tcgetattr(fd, &mode)) fail("tcgetattr");
    cfmakeraw(&mode);
    mode.c_cflag &= ~(CRTSCTS | HUPCL | CSTOPB);
    mode.c_cflag |= CLOCAL | CREAD;
    if (cfsetspeed(&mode, B2000000) || tcsetattr(fd, TCSANOW, &mode) ||
        tcflush(fd, TCIOFLUSH)) fail("serial configuration");
    return fd;
}

static pid_t spawn(int *pty, char **argv)
{
    const struct winsize size = {30, 80, 320, 240};
    pid_t child = forkpty(pty, NULL, NULL, &size);
    if (child < 0) fail("forkpty");
    if (!child) {
        setenv("TERM", "xterm-256color", 1);
        setenv("COLORTERM", "truecolor", 1);
        setenv("LC_ALL", "C.UTF-8", 1);
        unsetenv("COLUMNS");
        unsetenv("LINES");
        execvp(argv[0], argv);
        perror(argv[0]);
        _exit(127);
    }
    return child;
}

// One outstanding packet at a time. Resending after an ambiguous failure could
// duplicate text or inject a second terminal reply, so stop on any mismatch.
static size_t exchange(int fd, uint8_t kind, uint8_t seq, uint8_t *data, size_t size,
    uint8_t *response, uint32_t *sample)
{
    uint8_t header[BR_HEADER];
    br_header(header, kind, seq, data, size);
    transfer(fd, header, sizeof(header), 1);
    transfer(fd, data, size, 1);
    for (;;) {
        transfer(fd, header, sizeof(header), 0);
        size_t length = br_length(header);
        if (header[0] != 'B' || header[1] != 'R' || header[3] != seq || length > BR_REPLY) break;
        transfer(fd, response, length, 0);
        if (!br_valid(header, response)) break;
        if (header[2] == 'L' && kind == 'V' && (length == 4 || length == 8)) {
            sample[0] = br_load(response);
            sample[1] = (length == 8);
            sample[2] = length == 8 ? br_load(response+4) : 0;
            kind = 'D';
        } else if (header[2] == 'A' && kind != 'V') {
            return length;
        } else {
            if (header[2] == 'E' && length == 1)
                fprintf(stderr, "ESP32 reported boxrig status %u\n", response[0]);
            break;
        }
    }
    fprintf(stderr, "Invalid serial response at sequence %u. Check the board and restart the relay.\n", seq);
    exit(EXIT_FAILURE);
}

static int usage(const char *name)
{
    fprintf(stderr, "Usage: %s PORT [--verify] [--record FILE | --replay FILE] [-- COMMAND ...]\n", name);
    return 2;
}

int main(int argc, char **argv)
{
    if (argc < 2) return usage(argv[0]);
    const char *record = NULL, *replay = NULL;
    int verify = 0;
    char *demo[] = {"notcurses-demo", "-c", "d", NULL};
    char **command = demo;
    for (int i = 2; i < argc; ++i) {
        if (!strcmp(argv[i], "--verify")) verify = 1;
        else if (!strcmp(argv[i], "--record") && i+1 < argc) record = argv[++i];
        else if (!strcmp(argv[i], "--replay") && i+1 < argc) replay = argv[++i];
        else if (!strcmp(argv[i], "--") && i+1 < argc) {
            command = argv + i+1;
            break;
        } else return usage(argv[0]);
    }
    if (replay && (record || command != demo)) return usage(argv[0]);
    int source = -1;
    if (replay && (source = open(replay, O_RDONLY)) < 0) fail(replay);
    int fd = connect_board(argv[1]);
    uint8_t data[BR_PACKET], response[BR_REPLY], seq = 0;
    uint32_t sample[3] = {0};
    exchange(fd, 'S', seq++, data, 0, response, sample);
    FILE *log = NULL;
    if (record && !(log = fopen(record, "wbxe"))) fail(record);
    pid_t child = replay ? -1 : spawn(&source, command);
    size_t total = 0, replies = 0;
    for (;;) {
        ssize_t n = read(source, data, sizeof(data));
        if (n < 0 && errno == EINTR) continue;
        // A closed Linux PTY slave reports EIO after its final bytes.
        if (!n || (!replay && n < 0 && errno == EIO)) break;
        if (n < 0) fail("read PTY or recording");
        size_t count = exchange(fd, verify ? 'V' : 'D', seq++, data, (size_t)n, response, sample);
        if (log && fwrite(data, 1, (size_t)n, log) != (size_t)n) fail(record);
        total += (size_t)n;
        replies += count;
        if (count && !replay) transfer(source, response, count, 1);
        if (verify) printf("%zd %zu %08x %u %u %08x\n", n, count,
            br_hash(2166136261u, response, count), sample[0], sample[1], sample[2]);
    }
    exchange(fd, 'F', seq, data, 0, response, sample);
    close(fd);
    close(source);
    if (log && fclose(log)) fail(record);
    fprintf(stderr, "Sent %zu PTY bytes, received %zu reply bytes\n", total, replies);
    if (!replay) {
        int status;
        if (waitpid(child, &status, 0) < 0) fail("waitpid");
        return WIFEXITED(status) ? WEXITSTATUS(status) : EXIT_FAILURE;
    }
    return 0;
}
