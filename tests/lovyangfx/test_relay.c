/* boxrig - Under MIT. Exercise both transports with the same PTY application. */
#define _DEFAULT_SOURCE
#include <arpa/inet.h>
#include <assert.h>
#include <errno.h>
#include <fcntl.h>
#include <pty.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

static void transfer(int fd, uint8_t *bytes, size_t n, int sending)
{
    while (n) {
        ssize_t count = sending ? write(fd, bytes, n) : read(fd, bytes, n);
        if (count < 0 && errno == EINTR) continue;
        assert(count > 0);
        bytes += count;
        n -= (size_t)count;
    }
}

static void exercise(int argc, char **argv, int tcp)
{
    uint8_t data[65536], received[sizeof(data)];
    for (size_t i = 0; i < sizeof(data); ++i) data[i] = (uint8_t)i;
    uint8_t query[] = "\033[6n";
    uint8_t answer[] = "\033[19;4R\x11\x13\0\r\n";
    if (argc == 1) {
        struct winsize size;
        assert(ioctl(0, TIOCGWINSZ, &size) == 0);
        assert(size.ws_col == 80 && size.ws_row == 30);
        assert(size.ws_xpixel == 320 && size.ws_ypixel == 240);
        // Like the demo, write an ordinary line before entering raw mode.
        assert(write(1, "A\n", 2) == 2);
        struct termios mode;
        assert(tcgetattr(0, &mode) == 0);
        assert(!(mode.c_cflag & CRTSCTS));
        cfmakeraw(&mode);
        assert(tcsetattr(0, TCSANOW, &mode) == 0);
        transfer(1, query, sizeof(query)-1, 1);
        transfer(0, received, sizeof(answer)-1, 0);
        assert(!memcmp(answer, received, sizeof(answer)-1));
        // Both ends write more than the PTY can hold. Neither direction
        // may wait for a reply before draining the other one.
        transfer(1, data, sizeof(data), 1);
        transfer(0, received, sizeof(data), 0);
        assert(!memcmp(data, received, sizeof(data)));
        return;
    }
    assert(argc == 2);
    int master = -1, slave = -1, listener = -1;
    char replies[] = "/tmp/boxrig-replies-XXXXXX";
    int temp = mkstemp(replies);
    assert(temp >= 0 && close(temp) == 0 && unlink(replies) == 0);
    char port[128];
    if (tcp) {
        listener = socket(AF_INET, SOCK_STREAM | SOCK_CLOEXEC, 0);
        struct sockaddr_in addr = {.sin_family = AF_INET, .sin_addr.s_addr = htonl(INADDR_LOOPBACK)};
        socklen_t length = sizeof(addr);
        assert(listener >= 0 && !bind(listener, (struct sockaddr *)&addr, length));
        assert(!getsockname(listener, (struct sockaddr *)&addr, &length));
        assert(!listen(listener, 1));
        snprintf(port, sizeof(port), "%u", ntohs(addr.sin_port));
    } else assert(openpty(&master, &slave, port, NULL, NULL) == 0);
    pid_t child = fork();
    assert(child >= 0);
    if (!child) {
        if (tcp) {
            execl(argv[1], argv[1], "--tcp", "127.0.0.1", port,
                  "--replies", replies, "--", argv[0], (char *)NULL);
            _exit(127);
        }
        close(master);
        close(slave);
        execl(argv[1], argv[1], port, "--rtscts", "--replies", replies, "--", argv[0], (char *)NULL);
        _exit(127);
    }
    if (tcp) {
        master = accept(listener, NULL, NULL);
        assert(master >= 0);
    }
    transfer(master, received, 3, 0);
    assert(!memcmp("A\r\n", received, 3));
    transfer(master, received, sizeof(query)-1, 0);
    assert(!memcmp(query, received, sizeof(query)-1));
    struct termios mode;
    if (!tcp) {
        assert(!tcgetattr(slave, &mode) && cfgetospeed(&mode) == B2000000);
        assert(mode.c_cflag & CRTSCTS);
        assert(!(mode.c_iflag & (IXON | IXOFF | IXANY)));
    }
    transfer(master, answer, 1, 1);
    transfer(master, answer+1, sizeof(answer)-2, 1);
    pid_t writer = fork();
    assert(writer >= 0);
    if (!writer) {
        transfer(master, data, sizeof(data), 1);
        _exit(0);
    }
    transfer(master, received, sizeof(data), 0);
    assert(!memcmp(data, received, sizeof(data)));
    int status;
    assert(waitpid(writer, &status, 0) == writer && status == 0);
    if (tcp) {
        // A final reply can still be in flight after the application exits.
        assert(read(master, received, 1) == 0);
        transfer(master, answer, sizeof(answer)-1, 1);
        close(master);
    }
    assert(waitpid(child, &status, 0) == child && status == 0);
    int log = open(replies, O_RDONLY);
    assert(log >= 0);
    transfer(log, received, sizeof(answer)-1, 0);
    assert(!memcmp(answer, received, sizeof(answer)-1));
    transfer(log, received, sizeof(data), 0);
    assert(!memcmp(data, received, sizeof(data)));
    if (tcp) {
        transfer(log, received, sizeof(answer)-1, 0);
        assert(!memcmp(answer, received, sizeof(answer)-1));
    }
    assert(read(log, received, 1) == 0);
    close(log);
    // Replay binary data, using an explicit rate for the two-wire UART.
    struct timespec start, end;
    assert(clock_gettime(CLOCK_MONOTONIC, &start) == 0);
    child = fork();
    assert(child >= 0);
    if (!child) {
        if (tcp) {
            execl(argv[1], argv[1], "--tcp", "127.0.0.1", port, "--replay", replies, (char *)NULL);
            _exit(127);
        }
        close(master);
        close(slave);
        execl(argv[1], argv[1], port, "--rate", "65536", "--replay", replies, (char *)NULL);
        _exit(127);
    }
    if (tcp) {
        master = accept(listener, NULL, NULL);
        assert(master >= 0);
    }
    transfer(master, received, sizeof(answer)-1, 0);
    assert(!memcmp(answer, received, sizeof(answer)-1));
    transfer(master, received, sizeof(data), 0);
    assert(!memcmp(data, received, sizeof(data)));
    if (tcp) {
        transfer(master, received, sizeof(answer)-1, 0);
        assert(!memcmp(answer, received, sizeof(answer)-1));
        assert(read(master, received, 1) == 0);
        close(master);
        assert(waitpid(child, &status, 0) == child && status == 0);
        // A board that stops replying before the input is exhausted
        // must not be mistaken for successful completion.
        child = fork();
        assert(child >= 0);
        if (!child) {
            execl(argv[1], argv[1], "--tcp", "127.0.0.1", port, "--rate", "1024",
                  "--replay", replies, (char *)NULL);
            _exit(127);
        }
        master = accept(listener, NULL, NULL);
        assert(master >= 0 && shutdown(master, SHUT_WR) == 0);
        assert(waitpid(child, &status, 0) == child && WIFEXITED(status) && WEXITSTATUS(status) == 1);
        close(master);
        close(listener);
        assert(!unlink(replies));
        return;
    }
    assert(waitpid(child, &status, 0) == child && status == 0);
    assert(!tcgetattr(slave, &mode) && !(mode.c_cflag & CRTSCTS));
    assert(clock_gettime(CLOCK_MONOTONIC, &end) == 0);
    // Even if the first 4096 bytes were sent immediately, the rest take
    // at least 937 ms. Slow machines need no upper bound on throughput.
    assert((end.tv_sec - start.tv_sec) * 1000 + (end.tv_nsec - start.tv_nsec) / 1000000 >= 930);
    assert(unlink(replies) == 0);
    assert(fcntl(master, F_SETFL, O_NONBLOCK) == 0);
    assert(read(master, received, 1) == -1 && errno == EAGAIN);
    close(slave);
    close(master);
}

int main(int argc, char **argv)
{
    alarm(20);
    exercise(argc, argv, 0);
    if (argc == 2) {
        exercise(argc, argv, 1);
        puts("PASS transparent UART and TCP, RTS/CTS, replay, binary replies, half-close and geometry");
    }
}
