/* boxrig - Under MIT. Linux PTY relay. Only the board interprets the byte stream. */
#define _DEFAULT_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <pty.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>

static void fail(const char *what)
{
    perror(what);
    exit(EXIT_FAILURE);
}

static int connect_board(const char *port, struct termios *raw, int rtscts)
{
    int fd = open(port, O_RDWR | O_NOCTTY | O_NONBLOCK | O_CLOEXEC);
    if (fd < 0) fail(port);
    if (tcgetattr(fd, raw)) fail("tcgetattr");
    cfmakeraw(raw);
    raw->c_iflag &= ~(IXON | IXOFF | IXANY);
    raw->c_cflag &= ~(CRTSCTS | HUPCL | CSTOPB);
    raw->c_cflag |= CLOCAL | CREAD;
    if (rtscts) raw->c_cflag |= CRTSCTS;
    if (cfsetspeed(raw, B2000000) || tcsetattr(fd, TCSAFLUSH, raw))
        fail("serial configuration");
    return fd;
}

static pid_t spawn(int *pty, const struct termios *raw, char **argv)
{
    const struct winsize size = {30, 80, 320, 240};
    // Give ordinary text the same line endings as a Linux terminal. Programs
    // can put their slave in raw mode. Relay the master bytes unchanged.
    struct termios slave = *raw;
    slave.c_cflag &= ~CRTSCTS;
    slave.c_oflag = OPOST | ONLCR;
    pid_t child = forkpty(pty, NULL, &slave, &size);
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
    if (fcntl(*pty, F_SETFL, O_NONBLOCK) < 0) fail("nonblocking PTY");
    return child;
}

// Retain unwritten bytes independently in each direction. A slow consumer
// stops reads from its source, without holding up the reverse direction.
struct buffer {
    uint8_t data[4096];
    size_t offset, length;
};

static int receive(int fd, struct buffer *b, int pty)
{
    ssize_t n = read(fd, b->data, sizeof(b->data));
    if (n < 0 && (errno == EINTR || errno == EAGAIN)) return 1;
    // A closed Linux PTY slave reports EIO after its final bytes.
    if (!n || (pty && n < 0 && errno == EIO)) return 0;
    if (n < 0) fail("read");
    b->offset = 0;
    b->length = (size_t)n;
    return 1;
}

static void send_pending(int fd, struct buffer *b)
{
    ssize_t n = write(fd, b->data + b->offset, b->length);
    if (n < 0 && (errno == EINTR || errno == EAGAIN)) return;
    if (n <= 0) fail("write");
    b->offset += (size_t)n;
    b->length -= (size_t)n;
}

static int64_t milliseconds(void)
{
    struct timespec now;
    if (clock_gettime(CLOCK_MONOTONIC, &now)) fail("clock_gettime");
    return (int64_t)now.tv_sec * 1000 + now.tv_nsec / 1000000;
}

static int usage(const char *name)
{
    fprintf(stderr, "Usage: %s PORT [--rtscts] [--rate BYTES_PER_SEC] [--record FILE | --replay FILE] [--replies FILE] [-- COMMAND ...]\n", name);
    return 2;
}

int main(int argc, char **argv)
{
    if (argc < 2) return usage(argv[0]);
    const char *record = NULL, *replay = NULL, *responses = NULL;
    int rtscts = 0;
    long rate = -1;
    char *demo[] = {"notcurses-demo", "-c", "d", NULL};
    char **command = demo;
    for (int i = 2; i < argc; ++i) {
        if (!strcmp(argv[i], "--record") && i+1 < argc) record = argv[++i];
        else if (!strcmp(argv[i], "--replay") && i+1 < argc) replay = argv[++i];
        else if (!strcmp(argv[i], "--replies") && i+1 < argc) responses = argv[++i];
        else if (!strcmp(argv[i], "--rtscts")) rtscts = 1;
        else if (!strcmp(argv[i], "--rate") && i+1 < argc) {
            char *end;
            rate = strtol(argv[++i], &end, 10);
            if (end == argv[i] || *end || rate < 0 || rate > 200000) return usage(argv[0]);
        } else if (!strcmp(argv[i], "--") && i+1 < argc) {
            command = argv + i+1;
            break;
        } else return usage(argv[0]);
    }
    if (replay && (record || command != demo)) return usage(argv[0]);
    if (rate < 0) rate = rtscts ? 0 : 80000;
    int source = -1;
    if (replay && (source = open(replay, O_RDONLY)) < 0) fail(replay);
    struct termios raw;
    int fd = connect_board(argv[1], &raw, rtscts);
    FILE *log = NULL, *incoming = NULL;
    if (record && !(log = fopen(record, "wbxe"))) fail(record);
    if (responses && !(incoming = fopen(responses, "wbxe"))) fail(responses);
    pid_t child = replay ? -1 : spawn(&source, &raw, command);
    struct buffer to_board = {0}, to_child = {0};
    size_t total = 0, replies = 0;
    int64_t next_send = 0;
    for (;;) {
        // With only TX and RX connected, pace writes without blocking replies.
        // A zero rate leaves the 2 Mbps UART as the only speed limit.
        const int64_t delay = to_board.length && rate ? next_send - milliseconds() : 0;
        short app = (to_board.length ? 0 : POLLIN) | (to_child.length ? POLLOUT : 0);
        short uart = (to_child.length ? 0 : POLLIN) | (to_board.length && delay <= 0 ? POLLOUT : 0);
        struct pollfd ready[] = {{app ? source : -1, app, 0}, {uart ? fd : -1, uart, 0}};
        if (poll(ready, 2, delay > 0 ? (int)delay : -1) < 0) {
            if (errno == EINTR) continue;
            fail("poll");
        }
        app = ready[0].revents;
        uart = ready[1].revents;
        if ((uart & (POLLERR | POLLHUP | POLLNVAL)) || (app & POLLNVAL)) {
            fprintf(stderr, "Disconnected UART or invalid descriptor\n");
            return 1;
        }
        if (uart & POLLOUT) {
            size_t n = to_board.length;
            send_pending(fd, &to_board);
            n -= to_board.length;
            if (rate && n) next_send = milliseconds() + (1000 * n + rate - 1) / rate;
        }
        if (app & (POLLHUP | POLLERR)) to_child.length = 0;
        else if (app & POLLOUT) send_pending(source, &to_child);
        if (!to_board.length && (app & (POLLIN | POLLHUP | POLLERR))) {
            if (!receive(source, &to_board, !replay)) break;
            if (log && fwrite(to_board.data, 1, to_board.length, log) != to_board.length)
                fail(record);
            total += to_board.length;
        }
        if (uart & POLLIN) {
            if (!receive(fd, &to_child, 0)) {
                fprintf(stderr, "Serial input closed\n");
                return 1;
            }
            if (incoming && fwrite(to_child.data, 1, to_child.length, incoming) != to_child.length)
                fail(responses);
            replies += to_child.length;
            if (replay) to_child.length = 0;
        }
    }
    if (tcdrain(fd)) fail("serial drain");
    close(fd);
    close(source);
    if (log && fclose(log)) fail(record);
    if (incoming && fclose(incoming)) fail(responses);
    fprintf(stderr, "Sent %zu PTY bytes, received %zu reply bytes\n", total, replies);
    if (!replay) {
        int status;
        if (waitpid(child, &status, 0) < 0) fail("waitpid");
        return WIFEXITED(status) ? WEXITSTATUS(status) : EXIT_FAILURE;
    }
    return 0;
}
