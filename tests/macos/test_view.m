/* boxrig - Under MIT. */
#import <boxrig/macos.h>
#include "../frontend_component_fixture.h"
#include <assert.h>
#include <stdio.h>

static NSEvent *key(NSWindow *window, NSString *characters, NSEventModifierFlags flags)
{
    return [NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint modifierFlags:flags
        timestamp:0 windowNumber:window.windowNumber context:nil characters:characters
        charactersIgnoringModifiers:characters isARepeat:NO keyCode:0];
}

static void expect(boxrig_terminal *terminal, const char *text)
{
    const uint8_t *bytes;
    size_t length = boxrig_terminal_output_peek(terminal, &bytes);
    assert(length == strlen(text));
    if (length) {
        assert(memcmp(bytes, text, length) == 0);
        assert(boxrig_terminal_output_consume(terminal, length) == BOXRIG_STATUS_OK);
    }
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
        NSRect frame = NSMakeRect(0, 0, 600, 330);
        NSWindow *window = [[NSWindow alloc] initWithContentRect:frame styleMask:NSWindowStyleMaskTitled
            backing:NSBackingStoreBuffered defer:NO];
        window.releasedWhenClosed = NO;
        BoxrigTerminalView *view = [[BoxrigTerminalView alloc] initWithFrame:frame model:model session:NULL];
        assert(view != nil);
        [window.contentView addSubview:view];
        assert([window makeFirstResponder:view]);
        NSSize cell = view.cellSize;
        [view setFrameSize:NSMakeSize(cell.width * 40, cell.height * 8)];
        size_t rows, columns;
        boxrig_terminal_size(terminal, &rows, &columns);
        assert(rows == 8 && columns == 40);
        [view keyDown:key(window, @"\uf700", 0)];
        expect(terminal, "\033[A");
        [view keyDown:key(window, @"c", NSEventModifierFlagControl)];
        expect(terminal, "\003");
        size_t consumed;
        assert(boxrig_terminal_feed(terminal, (const uint8_t *)"boxrig", 6, &consumed) == BOXRIG_STATUS_OK);
        assert([view refresh]);
        CGImageRef image = [view copyTerminalImage];
        assert(image && CGImageGetWidth(image) == 40 * cell.width * window.backingScaleFactor);
        CGImageRelease(image);
        const char sample[] = "\033[Hfixture\r\npicture";
        assert(boxrig_terminal_feed(terminal, (const uint8_t *)sample, sizeof(sample)-1, &consumed) == BOXRIG_STATUS_OK);
        image = [view copyTerminalImage];
        assert(image != NULL);
        CGImageRelease(image);
        assert(boxrig_test_frontend_selection_fixture("macOS", view.terminalView));
        [view invalidate];
        [view removeFromSuperview];
        [window close];
        boxrig_ui_model_destroy(model);
        boxrig_terminal_destroy(terminal);
        [view invalidate];
        puts("PASS embedded AppKit view, grid, physical keys, presentation and teardown");
    }
    return 0;
}
