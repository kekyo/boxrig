/* boxrig - Under MIT. One raw TCP connection at a time, sharing one VT. */
#pragma once
#include "session.h"
#include <cerrno>
#include <unistd.h>
#ifdef ARDUINO_ARCH_ESP32
#include <lwip/sockets.h>
#else
#include <netinet/in.h>
#include <sys/ioctl.h>
#include <sys/select.h>
#include <sys/socket.h>
#endif

static int listen_tcp(uint32_t address, uint16_t port)
{
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return -1;
    sockaddr_in endpoint{};
    endpoint.sin_family = AF_INET;
    endpoint.sin_addr.s_addr = address;
    endpoint.sin_port = htons(port);
    if (bind(fd, reinterpret_cast<const sockaddr *>(&endpoint), sizeof(endpoint)) || listen(fd, 1)) {
        close(fd);
        return -1;
    }
    return fd;
}

// The shared output drain retains the unsent suffix after a short write.
class TcpOutput final : public Print {
public:
    explicit TcpOutput(int fd) : fd_(fd) {}
    size_t write(uint8_t byte) override { return write(&byte, 1); }
    size_t write(const uint8_t *data, size_t size) override {
        ssize_t n;
        do {
            n = send(fd_, data, size, 0);
        } while (n < 0 && errno == EINTR);
        return n > 0 ? size_t(n) : 0;
    }
private:
    int fd_;
};

enum class TcpResult { ready, incoming, closed, error };

// A missing synchronization terminator must expire even after disconnect.
// Block on the socket or the core's deadline, including between clients.
static TcpResult service_tcp(int fd, Boxrig &vt, DisplayTiming &timing, bool listening = false)
{
    uint64_t deadline;
    if (boxrig_terminal_next_animation_deadline(vt.terminal(), &deadline)) {
        const uint64_t now = timing.now();
        const uint64_t ms = deadline > now ? deadline - now : 0;
        timeval timeout{long(ms / 1000), long(ms % 1000 * 1000)};
        fd_set reads;
        FD_ZERO(&reads);
        FD_SET(fd, &reads);
        int n = select(fd + 1, &reads, nullptr, nullptr, &timeout);
        if (n < 0) return errno == EINTR ? TcpResult::ready : TcpResult::error;
        if (!n) return advance_time(vt, timing) == BOXRIG_STATUS_OK ?
            TcpResult::ready : TcpResult::error;
    }
    if (listening) return TcpResult::incoming;
    static uint8_t bytes[receive_size];
    const auto count = recv(fd, bytes, sizeof(bytes), 0);
    if (count < 0) return errno == EINTR ? TcpResult::ready : TcpResult::error;
    if (!count) return TcpResult::closed;
    int waiting = 0;
    if (ioctl(fd, FIONREAD, &waiting)) return TcpResult::error;
    TcpOutput wire(fd);
    if (advance_time(vt, timing) != BOXRIG_STATUS_OK ||
        feed_terminal(vt, wire, timing, bytes, count, waiting) != BOXRIG_STATUS_OK)
        return TcpResult::error;
    return TcpResult::ready;
}
