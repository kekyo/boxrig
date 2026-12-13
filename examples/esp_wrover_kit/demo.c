/* boxrig - Under MIT. */
#include "demo.h"
#include <stdio.h>

void wrover_demo(void *context, wrover_show_fn show)
{
    show(context, "palette",
        "\033[0m\033[?25l\033[2J\033[H\033[97;44m\033[2K  boxrig / ESP-WROVER-KIT"
        "\033[0m\033[3;3H320 x 240   |   40 columns x 18 rows"
        "\033[5;3H\033[96mANSI 16-color palette"
        "\033[6;3H\033[97;40m 00 \033[41m 01 \033[30;42m 02 \033[43m 03 "
        "\033[97;44m 04 \033[45m 05 \033[30;46m 06 \033[47m 07 "
        "\033[7;3H\033[97;100m 08 \033[30;101m 09 \033[102m 10 \033[103m 11 "
        "\033[104m 12 \033[105m 13 \033[106m 14 \033[107m 15 "
        "\033[0m\033[9;3H\033[96mStatus log"
        "\033[10;3H\033[92m[OK]\033[0m    Check complete"
        "\033[11;3H\033[93m[WARN]\033[0m  Retry in 2 s"
        "\033[12;3H\033[91m[FAIL]\033[0m  No sample"
        "\033[14;3HProgress  [----------------]   0%"
        "\033[16;3HA + U+65E5 + B  =>  A日B"
        "\033[18;3HBlock cursor", 1600);

    show(context, "progress", "\033[14;14H\033[92m####\033[0m\033[33G25%", 500);
    show(context, "progress", "\033[14;18H\033[92m####\033[0m\033[33G50%", 500);
    show(context, "reference", "\033[14;22H\033[92m##\033[0m\033[33G62%\033[18;17H\033[?25h", 3000);
    show(context, "progress", "\033[?25l\033[14;24H\033[92m##\033[0m\033[33G75%", 500);
    show(context, "progress", "\033[14;26H\033[92m####\033[0m\033[32G100%", 600);
    show(context, "cursor", "\033[18;3H\033[?25h", 500);
    show(context, "cursor", "\033[6C", 500);
    show(context, "cursor", "\033[17G", 500);

    for (int i = 0; i < 10; i++) {
        char digit[] = {(char)('0' + i), 0};
        show(context, "character", digit, 120);
    }
    /* At the last column, a write leaves the cursor in the same cell.
       Repositioning there cancels pending wrap before the next digit. */
    show(context, "cursor", "\033[?25l\033[40G", 200);
    for (int i = 0; i < 10; i++) {
        char digit[8];
        snprintf(digit, sizeof(digit), "\033[40G%d", i);
        show(context, "right-edge", digit, 120);
    }
    for (int i = 1; i <= 24; i++) {
        char line[64];
        snprintf(line, sizeof(line), "\r\n  \033[97;%dm %02d \033[0m  LCD scroll   %02d / 24",
            i % 2 ? 44 : 45, i, i);
        show(context, "scroll", line, i == 24 ? 2000 : 0);
    }
}
