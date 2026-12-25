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

static NSEvent *mouse(BoxrigTerminalView *view, NSEventType type, NSUInteger column)
{
    NSPoint point = NSMakePoint((column + 0.5) * view.cellSize.width, NSMaxY(view.bounds) - 2);
    return [NSEvent mouseEventWithType:type location:[view convertPoint:point toView:nil]
        modifierFlags:0 timestamp:0 windowNumber:view.window.windowNumber context:nil
        eventNumber:1 clickCount:1 pressure:1];
}

/* Copy a mixed-direction logical line before and after it moves to history. */
static void copy_bidi_line(BoxrigTerminalView *view, boxrig_terminal *terminal, NSPasteboard *board)
{
    size_t consumed;
    const char text[] = "\033[2J\033[HAאב12גZ";
    assert(boxrig_terminal_feed(terminal, (const uint8_t *)text, sizeof(text)-1, &consumed) == BOXRIG_STATUS_OK);
    for (int pass = 0; pass < 2; ++pass) {
        if (pass) {
            const char scroll[] = "\033[8;1H\r\n";
            assert(boxrig_terminal_feed(terminal, (const uint8_t *)scroll, sizeof(scroll)-1, &consumed) == BOXRIG_STATUS_OK);
            assert(boxrig_terminal_set_viewport_offset(terminal, 1) == BOXRIG_STATUS_OK);
        }
        CGImageRef image = [view copyTerminalImage];
        assert(image);
        CGImageRelease(image);
        [view mouseDown:mouse(view, NSEventTypeLeftMouseDown, 0)];
        [view mouseDragged:mouse(view, NSEventTypeLeftMouseDragged, 6)];
        [view mouseUp:mouse(view, NSEventTypeLeftMouseUp, 6)];
        [board clearContents];
        [view copy:nil];
        assert([[board stringForType:NSPasteboardTypeString] isEqualToString:@"Aאב12גZ"]);
    }
    assert(boxrig_terminal_set_viewport_offset(terminal, 0) == BOXRIG_STATUS_OK);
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
        NSPasteboard *board = [NSPasteboard pasteboardWithUniqueName];
        assert(view.pasteboard == NSPasteboard.generalPasteboard);
        view.pasteboard = board;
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
        id<NSTextInputClient> client = (id<NSTextInputClient>)view;
        assert([view conformsToProtocol:@protocol(NSTextInputClient)]);
        NSRange none = NSMakeRange(NSNotFound, 0);
        assert(boxrig_ui_view_set_grid_padding(view.terminalView, 4 * window.backingScaleFactor * BOXRIG_UI_FIXED_ONE) == BOXRIG_UI_OK);
        [view setFrameSize:NSMakeSize(cell.width * 40 + 8, cell.height * 8 + 8)];
        NSString *marked = @"😀にほん";
        [client setMarkedText:marked selectedRange:NSMakeRange(2, 3) replacementRange:none];
        assert(client.hasMarkedText && client.markedRange.length == 5);
        assert(NSEqualRanges(client.selectedRange, NSMakeRange(2, 3)));
        NSRange actual;
        NSRect spot = [client firstRectForCharacterRange:client.selectedRange actualRange:&actual];
        assert(spot.size.width > 0 && spot.size.height == view.cellSize.height);
        assert(NSIntersectsRect(window.frame, spot));
        NSRect emoji = [client firstRectForCharacterRange:NSMakeRange(0, 2) actualRange:&actual];
        assert(NSEqualRanges(actual, NSMakeRange(0, 2)));
        assert(emoji.size.width == 2 * view.cellSize.width);
        assert([client characterIndexForPoint:NSMakePoint(NSMidX(emoji), NSMidY(emoji))] == 0);
        NSRect kana = [client firstRectForCharacterRange:NSMakeRange(2, 1) actualRange:&actual];
        assert(NSMaxX(emoji) == NSMinX(kana));
        assert([client characterIndexForPoint:NSMakePoint(NSMidX(kana), NSMidY(kana))] == 2);
        assert([[[client attributedSubstringForProposedRange:client.selectedRange actualRange:&actual] string]
            isEqualToString:@"にほん"]);
        expect(terminal, "");
        [client doCommandBySelector:@selector(cancelOperation:)];
        assert(!client.hasMarkedText);
        expect(terminal, "");
        [client setMarkedText:@"にほん" selectedRange:NSMakeRange(3, 0) replacementRange:none];
        [client setMarkedText:[[NSAttributedString alloc] initWithString:@"日本"]
            selectedRange:NSMakeRange(0, 2) replacementRange:client.markedRange];
        expect(terminal, "");
        [client insertText:@"日本" replacementRange:client.markedRange];
        [client unmarkText];
        assert(!client.hasMarkedText);
        expect(terminal, "日本");
        assert(boxrig_ui_view_set_grid_padding(view.terminalView, 0) == BOXRIG_UI_OK);
        [view setFrameSize:NSMakeSize(cell.width * 40, cell.height * 8)];
        [view keyDown:key(window, @"x", NSEventModifierFlagOption)];
        expect(terminal, "\033x");
        /* Grid allocation changes invalidate a rectangular selection. Start
         * this interaction after restoring the original input geometry. */
        image = [view copyTerminalImage];
        assert(image != NULL);
        CGImageRelease(image);
        assert(boxrig_test_frontend_selection_fixture("macOS", view.terminalView));
        assert([view performKeyEquivalent:key(window, @"c", NSEventModifierFlagCommand)]);
        assert([[board stringForType:NSPasteboardTypeString] isEqualToString:@"ixt\nict"]);
        expect(terminal, "");
        assert([view.accessibilityValue containsString:@"fixture"]);
        assert([view.accessibilitySelectedText isEqualToString:@"ixt\nict"]);
        const char bracket[] = "\033[?2004h";
        assert(boxrig_terminal_feed(terminal, (const uint8_t *)bracket, sizeof(bracket)-1, &consumed) == BOXRIG_STATUS_OK);
        [board clearContents];
        assert([board setString:@"貼り付け" forType:NSPasteboardTypeString]);
        assert([view performKeyEquivalent:key(window, @"v", NSEventModifierFlagCommand)]);
        expect(terminal, "\033[200~貼り付け\033[201~");
        [view refresh];
        expect(terminal, "");
        NSString *large = [@"" stringByPaddingToLength:200000 withString:@"日本語" startingAtIndex:0];
        [board clearContents];
        assert([board setString:large forType:NSPasteboardTypeString]);
        assert([view performKeyEquivalent:key(window, @"v", NSEventModifierFlagCommand)]);
        NSMutableData *sent = [NSMutableData data];
        for (;;) {
            const uint8_t *data;
            size_t count = boxrig_terminal_output_peek(terminal, &data);
            if (!count) break;
            [sent appendBytes:data length:count];
            assert(boxrig_terminal_output_consume(terminal, count) == BOXRIG_STATUS_OK);
            assert([view refresh]);
        }
        NSString *pasted = [NSString stringWithFormat:@"\033[200~%@\033[201~", large];
        assert([sent isEqualToData:[pasted dataUsingEncoding:NSUTF8StringEncoding]]);
        const char link[] = "\033[H\033]8;;https://example.com/\033\\link\033]8;;\033\\";
        assert(boxrig_terminal_feed(terminal, (const uint8_t *)link, sizeof(link)-1, &consumed) == BOXRIG_STATUS_OK);
        image = [view copyTerminalImage];
        assert(image != NULL);
        CGImageRelease(image);
        __block NSString *opened = nil;
        view.activateLink = ^(NSString *uri) { opened = uri; };
        NSPoint point = [view convertPoint:NSMakePoint(2, NSMaxY(view.bounds)-2) toView:nil];
        NSEvent *click = [NSEvent mouseEventWithType:NSEventTypeLeftMouseDown location:point
            modifierFlags:NSEventModifierFlagCommand timestamp:0 windowNumber:window.windowNumber
            context:nil eventNumber:1 clickCount:1 pressure:1];
        [view mouseDown:click];
        assert([opened isEqualToString:@"https://example.com/"]);
        copy_bidi_line(view, terminal, board);
        [board releaseGlobally];
        const char focus[] = "\033[?1004h";
        assert(boxrig_terminal_feed(terminal, (const uint8_t *)focus, sizeof(focus)-1, &consumed) == BOXRIG_STATUS_OK);
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        [center postNotificationName:NSWindowDidBecomeKeyNotification object:window];
        expect(terminal, "\033[I");
        [client setMarkedText:@"かな" selectedRange:NSMakeRange(0, 2) replacementRange:none];
        [center postNotificationName:NSWindowDidResignKeyNotification object:window];
        assert(!client.hasMarkedText);
        expect(terminal, "\033[O");
        [view invalidate];
        [center postNotificationName:NSWindowDidBecomeKeyNotification object:window];
        expect(terminal, "");
        [view removeFromSuperview];
        [window close];
        boxrig_ui_model_destroy(model);
        boxrig_terminal_destroy(terminal);
        [view invalidate];
        puts("PASS embedded AppKit view, grid, physical keys, presentation and teardown");
    }
    return 0;
}
