/* boxrig - Under MIT. Native ESP-IDF LCD verification. */
#include <boxrig.h>
#include "../../BoxrigWrover/WroverKit.h"
#include "demo.h"
#include "readback.h"
#include <cstdio>
#include <cstring>

#ifdef ARDUINO
#error "This example must run on ESP-IDF alone"
#endif

static lgfx::LGFX_Device display;
static Boxrig terminal;

static void show(void *, const char *, const char *text, unsigned hold)
{
    const auto length = strlen(text);
    if (terminal.write(reinterpret_cast<const uint8_t *>(text), length) != length ||
        terminal.draw() != BOXRIG_STATUS_OK) abort();
    printf("readback=%08x\n", unsigned(readback(display)));
    vTaskDelay(pdMS_TO_TICKS(hold) + 1);
}

/** Run one full demo cycle, leaving the final screen visible. */
extern "C" void app_main()
{
    static_assert(Boxrig::cellWidth == 8, "Select the compact core");
    if (!begin_wrover_lcd(display) || terminal.begin(display) != BOXRIG_STATUS_OK) {
        puts("LCD initialization failed. Check the microSD slot and reset.");
        return;
    }
    wrover_demo(nullptr, show);
}
