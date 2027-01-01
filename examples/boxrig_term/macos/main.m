/* boxrig - Under MIT. */
#import <boxrig/macos.h>
#include "posix_application.h"
#import "notifications.h"
#include <dispatch/dispatch.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <sys/wait.h>
#include <unistd.h>

@interface TerminalHost : NSObject <NSApplicationDelegate, NSWindowDelegate>
- (int)run:(const boxrig_term_posix_config *)config;
@end

/* The source owns its duplicate until cancellation is acknowledged. The
 * runtime remains free to close the original PTY and diagnostic descriptors. */
static dispatch_source_t watch(int fd, dispatch_source_type_t type, dispatch_block_t handler)
{
    int copy = fcntl(fd, F_DUPFD_CLOEXEC, 3);
    if (copy < 0) return nil;
    dispatch_source_t source = dispatch_source_create(type, copy, 0, dispatch_get_main_queue());
    if (!source) { close(copy); return nil; }
    dispatch_source_set_cancel_handler(source, ^{ close(copy); });
    dispatch_source_set_event_handler(source, handler);
    dispatch_activate(source);
    return source;
}

static NSMenu *submenu(NSMenu *bar, NSString *title)
{
    NSMenu *menu = [[NSMenu alloc] initWithTitle:title];
    [bar addItemWithTitle:title action:NULL keyEquivalent:@""].submenu = menu;
    return menu;
}

static void install_menu(void)
{
    NSMenu *bar = [[NSMenu alloc] initWithTitle:@""];
    NSMenu *application = submenu(bar, @"boxrig_term");
    [application addItemWithTitle:@"Quit boxrig_term" action:@selector(terminate:) keyEquivalent:@"q"];
    NSMenu *file = submenu(bar, @"File");
    [file addItemWithTitle:@"Close" action:@selector(performClose:) keyEquivalent:@"w"];
    NSMenu *edit = submenu(bar, @"Edit");
    [edit addItemWithTitle:@"Copy" action:@selector(copy:) keyEquivalent:@"c"];
    [edit addItemWithTitle:@"Paste" action:@selector(paste:) keyEquivalent:@"v"];
    NSApp.mainMenu = bar;
}

@implementation TerminalHost {
    NSWindow *_window;
    BoxrigNotifications *_notifications;
    BoxrigTerminalView *_view;
    boxrig_term_posix_runtime *_runtime;
    boxrig_session *_session;
    boxrig_posix_pty *_pty;
    boxrig_term_posix_host_policy _policy;
    dispatch_source_t _reader, _writer, _diagnostic, _child;
    BOOL _closing, _finished, _failed, _scheduled;
    int _exitCode;
}

- (BOOL)hostItems
{
    boxrig_ui_host_item_consumer *consumer = boxrig_term_posix_runtime_host_consumer(_runtime);
    boxrig_host_item item;
    while (boxrig_ui_host_item_consumer_peek(consumer, &item)) {
        boxrig_host_request_result result = BOXRIG_HOST_REQUEST_DENIED;
        uint8_t *data = NULL;
        size_t length = 0;
        if (item.type == BOXRIG_HOST_ITEM_NOTIFICATION) {
            if (![_notifications processFocused:_window.isKeyWindow visible:_window.isVisible]) return NO;
            continue;
        } else if (item.type == BOXRIG_HOST_ITEM_CLIPBOARD_WRITE && _policy.allow_clipboard_write) {
            NSString *text = [[NSString alloc] initWithBytes:item.payload length:item.payload_length
                encoding:NSUTF8StringEncoding];
            if (text) {
                NSPasteboard *board = NSPasteboard.generalPasteboard;
                [board clearContents];
                result = [board setString:text forType:NSPasteboardTypeString] ?
                    BOXRIG_HOST_REQUEST_SUCCESS : BOXRIG_HOST_REQUEST_UNAVAILABLE;
            }
        } else if (item.type == BOXRIG_HOST_ITEM_TITLE && _policy.allow_title_change &&
            (item.flags & BOXRIG_TITLE_WINDOW) && !(item.flags & (BOXRIG_TITLE_STACK_PUSH | BOXRIG_TITLE_STACK_POP))) {
            NSString *title = [[NSString alloc] initWithBytes:item.payload length:item.payload_length
                encoding:NSUTF8StringEncoding];
            if (title) _window.title = title;
        } else if (item.type == BOXRIG_HOST_ITEM_BELL) {
            NSBeep();
        } else if (item.type == BOXRIG_HOST_ITEM_GRAPHICS_DATA) {
            result = boxrig_posix_read_graphics_transport(item.graphics_transport,
                _policy.allow_graphics_external, &data, &length);
        }
        BOOL ok = boxrig_ui_host_item_consumer_consume(consumer) == BOXRIG_UI_OK;
        if (ok && item.request_id)
            ok = boxrig_ui_host_item_consumer_complete(consumer, item.request_id, result, data, length) == BOXRIG_UI_OK;
        free(data);
        if (!ok) return NO;
    }
    return YES;
}

- (void)finish:(int)status
{
    if (_finished) return;
    _finished = YES;
    if (_reader) dispatch_source_cancel(_reader);
    if (_writer) dispatch_source_cancel(_writer);
    if (_diagnostic) dispatch_source_cancel(_diagnostic);
    if (_child) dispatch_source_cancel(_child);
    _exitCode = status;
    [NSApp stop:nil];
    /* stop: takes effect when the next AppKit event is dispatched. */
    [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint
        modifierFlags:0 timestamp:0 windowNumber:0 context:nil subtype:0 data1:0 data2:0] atStart:YES];
}

- (void)requestClose
{
    if (_finished || _closing || !_pty) return;
    _closing = YES;
    kill(boxrig_posix_pty_child(_pty), SIGHUP);
    /* A shell can trap HUP. Only escalate for our own still-unreaped child. */
    __weak TerminalHost *weak = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        TerminalHost *host = weak;
        if (host && !host->_finished && host->_pty) kill(boxrig_posix_pty_child(host->_pty), SIGKILL);
    });
}

- (void)windowWillClose:(NSNotification *)note
{
    (void)note;
    [self requestClose];
}

- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender
{
    (void)sender;
    [self requestClose];
    return NSTerminateCancel;
}

- (void)drain:(uint32_t)ready
{
    if (_finished || _failed) return;
    boxrig_session_dispatch_result result;
    if (boxrig_session_dispatch(_session, ready, &result) != BOXRIG_SESSION_OK ||
        ![self hostItems] || ![_view refresh]) {
        _failed = YES;
        [self requestClose];
        return;
    }
    __weak TerminalHost *weak = self;
    uint32_t interests = boxrig_session_interests(_session);
    if (result.peer_closed && _reader) {
        dispatch_source_cancel(_reader);
        _reader = nil;
    }
    if ((interests & BOXRIG_SESSION_INTEREST_WRITE) && !result.peer_closed) {
        if (!_writer) {
            _writer = watch(boxrig_posix_pty_descriptor(_pty), DISPATCH_SOURCE_TYPE_WRITE, ^{
                [weak drain:BOXRIG_SESSION_READY_WRITE];
            });
            if (!_writer) { _failed = YES; [self requestClose]; }
        }
    } else if (_writer) {
        dispatch_source_cancel(_writer);
        _writer = nil;
    }
    if (!_scheduled && (interests & BOXRIG_SESSION_INTEREST_DISPATCH) &&
        !(result.core_blocked && _writer)) {
        _scheduled = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            TerminalHost *host = weak;
            if (!host) return;
            host->_scheduled = NO;
            [host drain:BOXRIG_SESSION_READY_NONE];
        });
    }
}

- (void)spawnResult
{
    if (_finished || !_diagnostic) return;
    boxrig_posix_pty_spawn_result result;
    if (boxrig_posix_pty_get_spawn_result(_pty, &result) < 0) {
        _failed = YES;
        [self requestClose];
    } else if (result.state == BOXRIG_POSIX_PTY_SPAWN_PENDING) {
        return;
    } else if (result.state == BOXRIG_POSIX_PTY_SPAWN_FAILED) {
        fprintf(stderr, "boxrig_term: child setup stage %d: %s\n", result.stage, strerror(result.error_number));
        _failed = YES;
    }
    dispatch_source_cancel(_diagnostic);
    _diagnostic = nil;
}

- (void)childExited
{
    if (_finished) return;
    [self spawnResult];
    int code;
    if (boxrig_term_posix_runtime_wait(_runtime, false, &code) < 0 || _failed) code = 1;
    else if (_closing) code = 0;
    [self finish:code];
}

- (BOOL)start:(const boxrig_term_posix_config *)config
{
    _policy = config->host;
    if (boxrig_term_posix_runtime_create(config, &_runtime) < 0 ||
        boxrig_term_posix_runtime_start(_runtime, config) < 0) return NO;
    _pty = boxrig_term_posix_runtime_pty(_runtime);
    _session = boxrig_term_posix_runtime_session(_runtime);
    _notifications = [[BoxrigNotifications alloc] initWithConsumer:boxrig_term_posix_runtime_host_consumer(_runtime)
        policy:&config->host.notification submit:nil];
    if (!_notifications) return NO;
    __weak TerminalHost *weak = self;
    _child = dispatch_source_create(DISPATCH_SOURCE_TYPE_PROC, boxrig_posix_pty_child(_pty),
        DISPATCH_PROC_EXIT, dispatch_get_main_queue());
    if (!_child) return NO;
    dispatch_source_set_event_handler(_child, ^{ [weak childExited]; });
    dispatch_activate(_child);
    _diagnostic = watch(boxrig_posix_pty_spawn_descriptor(_pty), DISPATCH_SOURCE_TYPE_READ, ^{
        [weak spawnResult];
    });
    _reader = watch(boxrig_posix_pty_descriptor(_pty), DISPATCH_SOURCE_TYPE_READ, ^{
        [weak drain:BOXRIG_SESSION_READY_READ];
    });
    if (!_reader || !_diagnostic) return NO;
    NSRect frame = NSMakeRect(0, 0, 800, 480);
    _window = [[NSWindow alloc] initWithContentRect:frame styleMask:NSWindowStyleMaskTitled |
        NSWindowStyleMaskClosable | NSWindowStyleMaskResizable | NSWindowStyleMaskMiniaturizable
        backing:NSBackingStoreBuffered defer:NO];
    _window.delegate = self;
    _window.releasedWhenClosed = NO;
    _window.title = [NSString stringWithUTF8String:config->window_title];
    _view = [[BoxrigTerminalView alloc] initWithFrame:frame model:boxrig_term_posix_runtime_model(_runtime)
        session:_session];
    if (!_view) return NO;
    boxrig_ui_view_set_grid_alignment(_view.terminalView, config->grid_alignment);
    _view.activateLink = ^(NSString *uri) {
        NSURL *url = [NSURL URLWithString:uri];
        if (url.host.length && ([url.scheme.lowercaseString isEqualToString:@"https"] ||
            [url.scheme.lowercaseString isEqualToString:@"http"])) [NSWorkspace.sharedWorkspace openURL:url];
    };
    _view.prepareKey = ^(const boxrig_key_event *key) {
        TerminalHost *host = weak;
        if (host) boxrig_term_posix_runtime_prepare_key(host->_runtime, key);
    };
    _view.outputReady = ^{ [weak drain:BOXRIG_SESSION_READY_WRITE]; };
    _window.contentView = _view;
    _window.contentMinSize = NSMakeSize(_view.cellSize.width * 2, _view.cellSize.height * 2);
    [_window setContentSize:NSMakeSize(config->terminal.columns * _view.cellSize.width,
        config->terminal.rows * _view.cellSize.height)];
    [_window center];
    [_window makeFirstResponder:_view];
    [_window makeKeyAndOrderFront:nil];
    return YES;
}

- (int)run:(const boxrig_term_posix_config *)config
{
    NSApp.delegate = self;
    [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
    install_menu();
    if ([self start:config]) {
        [NSApp activate];
        [NSApp run];
    } else {
        perror("boxrig_term: startup");
        if (_pty) {
            kill(boxrig_posix_pty_child(_pty), SIGKILL);
            int code;
            boxrig_term_posix_runtime_wait(_runtime, false, &code);
        }
        [self finish:1];
    }
    _window.delegate = nil;
    [_notifications invalidate];
    [_view invalidate];
    [_window orderOut:nil];
    boxrig_term_posix_runtime_destroy(_runtime, _exitCode);
    _runtime = NULL;
    _pty = NULL;
    NSApp.delegate = nil;
    return _exitCode;
}
@end

int main(int argc, char **argv)
{
    @autoreleasepool {
        char *command[2];
        boxrig_term_posix_config config;
        boxrig_term_posix_environment environment = {
            .shell = getenv("SHELL"), .terminal_type = getenv("BOXRIG_TERM"),
            .grid_alignment = getenv("BOXRIG_GRID_ALIGNMENT"),
            .allow_graphics_external = getenv("BOXRIG_ALLOW_GRAPHICS_EXTERNAL"),
            .allow_notifications = getenv("BOXRIG_ALLOW_NOTIFICATIONS")
        };
        if (!environment.shell || !*environment.shell) environment.shell = "/bin/zsh";
        if (boxrig_term_posix_prepare_environment() < 0 || boxrig_term_posix_configure(argc, argv,
            BOXRIG_TERM_POSIX_RENDERER_FRONTEND_NONE, &environment, command, &config) != BOXRIG_TERM_POSIX_CONFIG_OK) {
            fprintf(stderr, "usage: boxrig_term [-- command [args...]]\n");
            return 2;
        }
        [NSApplication sharedApplication];
        TerminalHost *host = [TerminalHost new];
        return [host run:&config];
    }
}
