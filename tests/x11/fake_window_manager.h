/* boxrig - Under MIT. */
#ifndef BOXRIG_TEST_FAKE_WINDOW_MANAGER_H
#define BOXRIG_TEST_FAKE_WINDOW_MANAGER_H

#include <stdbool.h>
#include <X11/Xatom.h>
#include <X11/Xlib.h>

static bool configure_fake_window_manager(Display *display, Window root)
{
    Atom supported = XInternAtom(display, "_NET_SUPPORTED", False);
    Atom supporting_check =
        XInternAtom(display, "_NET_SUPPORTING_WM_CHECK", False);
    Atom wm_name = XInternAtom(display, "_NET_WM_NAME", False);
    Atom utf8_string = XInternAtom(display, "UTF8_STRING", False);
    Atom state = XInternAtom(display, "_NET_WM_STATE", False);
    Atom maximized_horizontal =
        XInternAtom(display, "_NET_WM_STATE_MAXIMIZED_HORZ", False);
    Atom maximized_vertical =
        XInternAtom(display, "_NET_WM_STATE_MAXIMIZED_VERT", False);
    Atom moveresize = XInternAtom(display, "_NET_WM_MOVERESIZE", False);
    Atom atoms[4];
    Window check_window;
    static const unsigned char name[] = "boxrig-test-wm";

    if (supported == None || supporting_check == None || wm_name == None ||
        utf8_string == None || state == None || maximized_horizontal == None ||
        maximized_vertical == None || moveresize == None) {
        return false;
    }
    check_window = XCreateSimpleWindow(
        display, root, -1, -1, 1, 1, 0, 0, 0);
    if (check_window == None) {
        return false;
    }
    XChangeProperty(
        display,
        root,
        supporting_check,
        XA_WINDOW,
        32,
        PropModeReplace,
        (unsigned char *)&check_window,
        1);
    XChangeProperty(
        display,
        check_window,
        supporting_check,
        XA_WINDOW,
        32,
        PropModeReplace,
        (unsigned char *)&check_window,
        1);
    XChangeProperty(
        display,
        check_window,
        wm_name,
        utf8_string,
        8,
        PropModeReplace,
        name,
        sizeof(name) - 1);
    atoms[0] = state;
    atoms[1] = maximized_horizontal;
    atoms[2] = maximized_vertical;
    atoms[3] = moveresize;
    XChangeProperty(
        display,
        root,
        supported,
        XA_ATOM,
        32,
        PropModeReplace,
        (unsigned char *)atoms,
        4);
    XSync(display, False);
    return true;
}

static bool set_fake_maximized(
    Display *display,
    Window window,
    bool maximized,
    unsigned int width,
    unsigned int height)
{
    Atom state = XInternAtom(display, "_NET_WM_STATE", False);
    Atom maximized_atoms[2];

    maximized_atoms[0] =
        XInternAtom(display, "_NET_WM_STATE_MAXIMIZED_HORZ", False);
    maximized_atoms[1] =
        XInternAtom(display, "_NET_WM_STATE_MAXIMIZED_VERT", False);
    if (state == None || maximized_atoms[0] == None ||
        maximized_atoms[1] == None || width == 0 || height == 0) {
        return false;
    }
    if (maximized) {
        XChangeProperty(
            display,
            window,
            state,
            XA_ATOM,
            32,
            PropModeReplace,
            (unsigned char *)maximized_atoms,
            2);
    } else {
        XDeleteProperty(display, window, state);
    }
    XResizeWindow(display, window, width, height);
    XSync(display, False);
    return true;
}

#endif
