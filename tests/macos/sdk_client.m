/* This consumer is compiled in an empty directory with just the packaged SDK. */
#import <boxrig/macos.h>
#include <boxrig/posix.h>
#include <assert.h>
#include <errno.h>
#include <poll.h>
#include <stdio.h>
#include <sys/wait.h>

static void wait_for_text(BoxrigTerminalView *view, boxrig_session *session, int fd, NSString *expected)
{
    while (![view.accessibilityValue containsString:expected]) {
        uint32_t interests = boxrig_session_interests(session);
        uint32_t ready = BOXRIG_SESSION_READY_NONE;
        if (!(interests & BOXRIG_SESSION_INTEREST_DISPATCH)) {
            struct pollfd descriptor = {.fd = fd, .events = POLLIN};
            if (interests & BOXRIG_SESSION_INTEREST_WRITE) descriptor.events |= POLLOUT;
            int result = poll(&descriptor, 1, 10000);
            if (result < 0 && errno == EINTR) continue;
            assert(result == 1);
            if (descriptor.revents & (POLLIN | POLLHUP)) ready |= BOXRIG_SESSION_READY_READ;
            if (descriptor.revents & POLLOUT) ready |= BOXRIG_SESSION_READY_WRITE;
        }
        boxrig_session_dispatch_result result;
        assert(boxrig_session_dispatch(session, ready, &result) == BOXRIG_SESSION_OK);
        assert([view refresh]);
        assert(!result.peer_closed || [view.accessibilityValue containsString:expected]);
    }
    CGImageRef image = [view copyTerminalImage];
    assert(image != NULL);
    CGImageRelease(image);
}

static void press(BoxrigTerminalView *view, NSString *text, NSEventModifierFlags flags)
{
    [view keyDown:[NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint modifierFlags:flags
        timestamp:0 windowNumber:view.window.windowNumber context:nil characters:text
        charactersIgnoringModifiers:text isARepeat:NO keyCode:0]];
}

int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        boxrig_terminal_config config = boxrig_terminal_config_default();
        boxrig_terminal *terminal;
        boxrig_ui_model *model;
        assert(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
        assert(boxrig_ui_model_create(terminal, &model) == BOXRIG_UI_OK);
        char *args[] = {"/bin/zsh", "-f", "-c",
            "stty -echo; trap 'echo INTERRUPTED; exit 0' INT; echo READY; "
            "read -r word; echo reply-$word; stty size; read -r more; exit 42", NULL};
        boxrig_posix_pty *pty;
        assert(boxrig_posix_pty_spawn(args, "xterm-256color", config.rows, config.columns, &pty) == 0);
        int fd = boxrig_posix_pty_descriptor(pty);
        boxrig_session_config limits = boxrig_session_config_default();
        boxrig_session *session;
        assert(boxrig_posix_pty_session_create(terminal, pty, &limits, &session) == BOXRIG_SESSION_OK);
        NSRect frame = NSMakeRect(0, 0, 640, 360);
        NSWindow *window = [[NSWindow alloc] initWithContentRect:frame styleMask:NSWindowStyleMaskTitled
            backing:NSBackingStoreBuffered defer:NO];
        window.releasedWhenClosed = NO;
        BoxrigTerminalView *view = [[BoxrigTerminalView alloc] initWithFrame:frame model:model session:session];
        assert(view);
        [window.contentView addSubview:view];
        assert([window makeFirstResponder:view]);
        wait_for_text(view, session, fd, @"READY");
        [view setFrameSize:NSMakeSize(view.cellSize.width * 41, view.cellSize.height * 9)];
        [view insertText:@"hello" replacementRange:NSMakeRange(NSNotFound, 0)];
        press(view, @"\r", 0);
        wait_for_text(view, session, fd, @"reply-hello");
        wait_for_text(view, session, fd, @"9 41");
        press(view, @"c", NSEventModifierFlagControl);
        wait_for_text(view, session, fd, @"INTERRUPTED");
        int status;
        assert(boxrig_posix_pty_wait(pty, &status) == 0 && WIFEXITED(status) && WEXITSTATUS(status) == 0);
        [view invalidate];
        [window close];
        boxrig_session_destroy(session);
        boxrig_posix_pty_destroy(pty);
        boxrig_ui_model_destroy(model);
        boxrig_terminal_destroy(terminal);
        puts("PASS external SDK application, shell input, resize, Ctrl+C and child cleanup");
    }
    return 0;
}
