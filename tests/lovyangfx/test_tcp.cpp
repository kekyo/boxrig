/* boxrig - Under MIT. Run the board's socket path on a loopback network. */
#include <cassert>
#include <cstdio>
#include <string>
#include "../../examples/esp_wrover_notcurses/tcp.h"

int main()
{
    alarm(15);
    lgfx::LGFXBase lcd(320, 240);
    Boxrig vt;
    static uint64_t now = 100;
    DisplayTiming timing{[] { return now; }, 0};
    assert(vt.begin(lcd, terminal_config()) == BOXRIG_STATUS_OK && timing.draw(vt) == BOXRIG_STATUS_OK);
    const auto blank = lcd.pixels;
    int listener = listen_tcp(htonl(INADDR_LOOPBACK), 0);
    sockaddr_in address{};
    socklen_t length = sizeof(address);
    assert(listener >= 0 && !getsockname(listener, reinterpret_cast<sockaddr *>(&address), &length));
    int client = -1;
    int peer = -1;
    const auto connect_client = [&] {
        client = socket(AF_INET, SOCK_STREAM, 0);
        assert(client >= 0 && !connect(client, reinterpret_cast<sockaddr *>(&address), length));
        peer = accept(listener, nullptr, nullptr);
        assert(peer >= 0);
    };
    const auto input = [&](const std::string &s) {
        assert(send(client, s.data(), s.size(), 0) == ssize_t(s.size()));
        assert(service_tcp(peer, vt, timing) == TcpResult::ready);
    };
    const auto expect = [&](const std::string &s) {
        std::string reply(s.size(), ' ');
        assert(recv(client, reply.data(), s.size(), MSG_WAITALL) == ssize_t(s.size()));
        assert(reply == s);
    };
    const auto finish = [&] {
        assert(!shutdown(client, SHUT_WR));
        assert(service_tcp(peer, vt, timing) == TcpResult::closed);
        close(peer);
        close(client);
    };
    connect_client();
    input("\033[?2026h\033[?25l\033[41m \033[6");
    input("n\033[16t\033[14t\033[?202");
    expect("\033[1;2R\033[6;8;4t\033[4;240;320t");
    assert(lcd.pixels == blank);
    input("6l\033[?2026h\033[42m\033[H ");
    assert(lcd.pixels[0] == 0xc986);
    now += 1001;
    assert(service_tcp(peer, vt, timing) == TcpResult::ready);
    assert(lcd.pixels[0] == 0x0def);
    input("\033[7;14HABCDE");
    finish();
    connect_client();
    input("\033[6n");
    expect("\033[7;19R");
#if BOXRIG_LGFX_KITTY_GRAPHICS
    input("\033[?25l\033[H\033_Ga=T,C=1,i=7,f=24,s=1,v=1;/w");
    input("AA\033\\");
    assert(lcd.pixels[0] == 0xf800);
    expect("\033_Gi=7;OK\033\\");
    input("\033_Ga=d,d=I,i=7\033\\");
    assert(lcd.pixels[0] != 0xf800);
#endif
    finish();
    close(listener);
    puts("PASS TCP fragments, geometry, completed updates, idle timeout and reconnect");
}
