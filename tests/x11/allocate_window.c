/* boxrig - Under MIT. */
#include <X11/Xlib.h>
#include <stdio.h>
#include <string.h>
#include "fake_window_manager.h"

/* Assign the exact client extent, as a tiling WM may do regardless of hints. */
int main(int argc, char **argv)
{
    unsigned long window;
    unsigned int width, height;
    Display *display = XOpenDisplay(NULL);
    if (display == NULL) return 1;
    if (argc == 2 && strcmp(argv[1], "--wm") == 0) {
        if (!configure_fake_window_manager(display, DefaultRootWindow(display))) return 1;
        puts("ready");
        fflush(stdout);
        (void)getchar();
        XCloseDisplay(display);
        return 0;
    }
    bool maximize = argc == 5 && strcmp(argv[4], "--maximize") == 0;
    if ((argc != 4 && !maximize) || sscanf(argv[1], "%lu", &window) != 1 ||
        sscanf(argv[2], "%u", &width) != 1 || sscanf(argv[3], "%u", &height) != 1 ||
        width == 0 || height == 0) return 2;
    if (maximize) {
        if (!set_fake_maximized(display, window, true, width, height)) return 1;
    } else {
        XResizeWindow(display, window, width, height);
    }
    XCloseDisplay(display);
    return 0;
}
