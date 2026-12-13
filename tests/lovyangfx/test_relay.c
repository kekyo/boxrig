/* boxrig - Under MIT. Emulate the FTDI peer, including a reply and a bad ACK. */
#define _DEFAULT_SOURCE
#include "../../examples/esp_wrover_notcurses/link.h"
#include <assert.h>
#include <errno.h>
#include <pty.h>
#include <stdio.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

static void receive(int fd, uint8_t *p, size_t n)
{
    while (n) {
        ssize_t size = read(fd, p, n);
        assert(size > 0);
        p += size;
        n -= (size_t)size;
    }
}

static void exercise(const char *relay, int corrupt)
{
    int fd, slave;
    char port[128];
    assert(openpty(&fd, &slave, port, NULL, NULL) == 0);
    pid_t child = fork();
    assert(child >= 0);
    if (!child) {
        close(fd);
        close(slave);
        execl(relay, relay, port, "--", "sh", "-ec",
            "test \"$(stty size)\" = '30 80'; stty raw -echo; "
            "printf '\\033[6n'; test \"$(dd bs=1 count=2 2>/dev/null)\" = OK; "
            "printf 'a\\000b\\r\\n'", (char *)NULL);
        _exit(127);
    }
    uint8_t output[32], header[BR_HEADER], sequence = 0;
    size_t count = 0;
    for (;;) {
        receive(fd, header, BR_HEADER);
        const size_t n = br_length(header);
        assert(n <= sizeof(output) - count);
        receive(fd, output + count, n);
        assert(br_valid(header, output + count));
        assert(header[3] == sequence);
        const uint8_t kind = header[2];
        assert(kind == (sequence ? (n ? 'D' : 'F') : 'S'));
        count += n;
        const size_t reply = n && count == 4 ? 2 : 0;
        br_header(header, 'A', sequence++, (const uint8_t *)"OK", reply);
        if (corrupt && n) header[7] ^= 1;
        assert(write(fd, header, BR_HEADER) == BR_HEADER);
        if (reply) assert(write(fd, "OK", 2) == 2);
        if (kind == 'F' || (corrupt && n)) break;
    }
    if (!corrupt) assert(count == 9 && memcmp(output, "\033[6na\0b\r\n", count) == 0);
    int status;
    assert(waitpid(child, &status, 0) == child && WIFEXITED(status));
    assert((WEXITSTATUS(status) == 0) == !corrupt);
    close(slave);
    close(fd);
}

int main(int argc, char **argv)
{
    assert(argc == 2);
    alarm(30);
    exercise(argv[1], 0);
    exercise(argv[1], 1);
    puts("PASS relay geometry, PTY replies, binary data and rejection of a corrupt ACK");
}
