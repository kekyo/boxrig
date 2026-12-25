/* boxrig - Under MIT. */
#import <boxrig/macos.h>
#include "ui/accessible.h"
#include <math.h>
#include <time.h>

@interface BoxrigInput : NSObject {
@public
    boxrig_key_event key;
    NSData *bytes;
    BOOL paste, commit;
    boxrig_paste_phase phase;
    size_t offset, chunk;
}
@end
@implementation BoxrigInput
@end

static BOOL validRange(NSRange range, NSUInteger length)
{
    return range.location <= length && range.length <= length - range.location;
}

@interface BoxrigTerminalView ()
@property(nonatomic, strong) NSTimer *blinkTimer;
- (void)advanceAnimation:(uint64_t)generation;
- (void)enqueueCommit:(NSData *)data;
- (void)drainInput;
@end

static boxrig_status commit_text(const char *text, size_t length, void *context)
{
    if (length) [(__bridge BoxrigTerminalView *)context enqueueCommit:[NSData dataWithBytes:text length:length]];
    return BOXRIG_STATUS_OK;
}

static boxrig_ui_status read_time(void *context, uint64_t *now)
{
    (void)context;
    struct timespec value;
    if (clock_gettime(CLOCK_MONOTONIC, &value)) return BOXRIG_UI_UNAVAILABLE;
    *now = (uint64_t)value.tv_sec * 1000 + value.tv_nsec / 1000000;
    return BOXRIG_UI_OK;
}

static void cancel_timer(void *context)
{
    BoxrigTerminalView *view = (__bridge BoxrigTerminalView *)context;
    [view.blinkTimer invalidate];
    view.blinkTimer = nil;
}

static boxrig_ui_status reserve_timer(void *context, uint64_t deadline, uint64_t generation)
{
    uint64_t now;
    if (read_time(context, &now) != BOXRIG_UI_OK) return BOXRIG_UI_UNAVAILABLE;
    BoxrigTerminalView *view = (__bridge BoxrigTerminalView *)context;
    __weak BoxrigTerminalView *weakView = view;
    NSTimer *timer = [NSTimer timerWithTimeInterval:(deadline > now ? deadline - now : 1) / 1000.0
        repeats:NO block:^(NSTimer *fired) {
            (void)fired;
            [weakView advanceAnimation:generation];
        }];
    cancel_timer(context);
    view.blinkTimer = timer;
    [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
    return BOXRIG_UI_OK;
}

static void request_frame(void *context)
{
    [(__bridge BoxrigTerminalView *)context setNeedsDisplay:YES];
}

static uint32_t modifiers(NSEvent *event)
{
    NSEventModifierFlags flags = event.modifierFlags;
    return ((flags & NSEventModifierFlagShift) ? BOXRIG_MODIFIER_SHIFT : 0) |
        ((flags & NSEventModifierFlagControl) ? BOXRIG_MODIFIER_CONTROL : 0) |
        ((flags & NSEventModifierFlagOption) ? BOXRIG_MODIFIER_ALT : 0) |
        ((flags & NSEventModifierFlagCommand) ? BOXRIG_MODIFIER_SUPER : 0);
}

static boxrig_key special_key(unichar c)
{
    if (c >= NSF1FunctionKey && c <= NSF35FunctionKey) return (boxrig_key)(BOXRIG_KEY_F1 + c - NSF1FunctionKey);
    switch (c) {
        case '\r': case '\n': case 3: return BOXRIG_KEY_ENTER;
        case 127: case 8: return BOXRIG_KEY_BACKSPACE;
        case '\t': case 25: return BOXRIG_KEY_TAB;
        case 27: return BOXRIG_KEY_ESCAPE;
        case NSUpArrowFunctionKey: return BOXRIG_KEY_UP;
        case NSDownArrowFunctionKey: return BOXRIG_KEY_DOWN;
        case NSLeftArrowFunctionKey: return BOXRIG_KEY_LEFT;
        case NSRightArrowFunctionKey: return BOXRIG_KEY_RIGHT;
        case NSHomeFunctionKey: return BOXRIG_KEY_HOME;
        case NSEndFunctionKey: return BOXRIG_KEY_END;
        case NSInsertFunctionKey: return BOXRIG_KEY_INSERT;
        case NSDeleteFunctionKey: return BOXRIG_KEY_DELETE;
        case NSPageUpFunctionKey: return BOXRIG_KEY_PAGE_UP;
        case NSPageDownFunctionKey: return BOXRIG_KEY_PAGE_DOWN;
        default: return BOXRIG_KEY_NONE;
    }
}

@implementation BoxrigTerminalView {
    boxrig_terminal *_terminal;
    boxrig_session *_session;
    boxrig_ui_view *_terminalView;
    boxrig_coregraphics_renderer *_renderer;
    boxrig_font_effective_metrics _metrics;
    boxrig_ui_animation_runtime *_animation;
    boxrig_composition *_composition;
    CGFloat _wheel;
    BOOL _selecting, _focused;
    NSAttributedString *_marked;
    NSRange _markedSelection;
    NSMutableArray<BoxrigInput *> *_inputs;
}

- (instancetype)initWithFrame:(NSRect)frame model:(boxrig_ui_model *)model session:(boxrig_session *)session
{
    self = [super initWithFrame:frame];
    if (!self || !model) return nil;
    _terminal = boxrig_ui_model_terminal(model);
    if (session && boxrig_session_terminal(session) != _terminal) return nil;
    _session = session;
    _pasteboard = NSPasteboard.generalPasteboard;
    _inputs = [NSMutableArray array];
    boxrig_ui_view_config config = boxrig_ui_view_config_default();
    boxrig_ui_animation_scheduler scheduler = {(__bridge void *)self, read_time, reserve_timer, cancel_timer};
    if (boxrig_ui_view_create(model, &config, &_terminalView) != BOXRIG_UI_OK ||
        boxrig_ui_view_acquire_layout_authority(_terminalView) != BOXRIG_UI_OK ||
        boxrig_ui_animation_runtime_create(&scheduler, &_animation) != BOXRIG_UI_OK ||
        boxrig_ui_animation_runtime_attach(_animation, _terminalView) != BOXRIG_UI_OK ||
        boxrig_composition_create(_terminal, boxrig_composition_limits_default(), &_composition) != BOXRIG_COMPOSITION_OK ||
        boxrig_composition_set_commit_sink(_composition, commit_text, (__bridge void *)self) != BOXRIG_COMPOSITION_OK ||
        boxrig_ui_view_set_frame_request_callback(_terminalView, request_frame, (__bridge void *)self) != BOXRIG_UI_OK)
        return nil;
    (void)boxrig_ui_view_set_grid_alignment(_terminalView, BOXRIG_UI_GRID_TOP);
    if (![self fitGrid]) return nil;
    return self;
}

- (void)invalidate
{
    if (!_terminalView) return;
    [self stopWatchingWindow];
    self.outputReady = nil;
    self.prepareKey = nil;
    self.activateLink = nil;
    _inputs = nil;
    _marked = nil;
    boxrig_ui_view_set_frame_request_callback(_terminalView, NULL, NULL);
    boxrig_ui_animation_runtime_detach(_terminalView);
    boxrig_ui_animation_runtime_destroy(_animation);
    _animation = NULL;
    [_blinkTimer invalidate];
    boxrig_composition_destroy(_composition);
    _composition = NULL;
    boxrig_coregraphics_destroy(_renderer);
    _renderer = NULL;
    boxrig_ui_view_destroy(_terminalView);
    _terminalView = NULL;
    _session = NULL;
    _terminal = NULL;
}

- (void)dealloc { [self invalidate]; }
- (boxrig_ui_view *)terminalView { return _terminalView; }
- (NSSize)cellSize
{
    if (!_renderer) return NSZeroSize;
    return NSMakeSize(_metrics.cell_width / _metrics.output_scale, _metrics.cell_height / _metrics.output_scale);
}

- (BOOL)fitGrid
{
    if (!_terminalView) return NO;
    CGFloat scale = self.window ? self.window.backingScaleFactor : 1;
    if (!_renderer || _metrics.output_scale != scale) {
        boxrig_coregraphics_renderer *candidate;
        boxrig_font_effective_metrics metrics;
        if (boxrig_coregraphics_create(15, scale, &candidate, &metrics) != BOXRIG_RENDERER_OK) return NO;
        metrics.layout_revision = _metrics.layout_revision + 1;
        if (boxrig_ui_view_commit_cell_metrics(_terminalView, &metrics) != BOXRIG_UI_OK) {
            boxrig_coregraphics_destroy(candidate);
            return NO;
        }
        boxrig_coregraphics_destroy(_renderer);
        _renderer = candidate;
        _metrics = metrics;
    }
    NSSize pixels = self.window ? [self convertRectToBacking:self.bounds].size : self.bounds.size;
    if (pixels.width < 1 || pixels.height < 1) return YES;
    boxrig_ui_allocation_input input = {
        .allocation_width = (int64_t)floor(pixels.width) * BOXRIG_UI_FIXED_ONE,
        .allocation_height = (int64_t)floor(pixels.height) * BOXRIG_UI_FIXED_ONE,
        .cell_width = _metrics.cell_width * BOXRIG_UI_FIXED_ONE,
        .cell_height = _metrics.cell_height * BOXRIG_UI_FIXED_ONE,
        .cell_metrics_revision = _metrics.layout_revision
    };
    boxrig_ui_layout_result result;
    if (boxrig_ui_view_accept_allocation(_terminalView, &input, &result) != BOXRIG_UI_OK) return NO;
    boxrig_ui_layout_action action;
    if (boxrig_ui_view_take_layout_action(_terminalView, &action) && action.kind == BOXRIG_UI_LAYOUT_ACTION_GRID_RESIZE) {
        size_t rows = action.value.grid_resize.rows, columns = action.value.grid_resize.columns;
        if (_session ? boxrig_session_resize(_session, rows, columns) != BOXRIG_SESSION_OK :
            boxrig_terminal_resize(_terminal, rows, columns) != BOXRIG_STATUS_OK) return NO;
    }
    return [self refresh];
}

- (void)setFrameSize:(NSSize)size { [super setFrameSize:size]; [self fitGrid]; }
- (void)stopWatchingWindow
{
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center removeObserver:self name:NSWindowDidBecomeKeyNotification object:self.window];
    [center removeObserver:self name:NSWindowDidResignKeyNotification object:self.window];
}
- (void)viewWillMoveToWindow:(NSWindow *)window
{
    if (_terminalView) {
        [self stopWatchingWindow];
        if (window) {
            NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
            [center addObserver:self selector:@selector(windowKeyChanged:)
                name:NSWindowDidBecomeKeyNotification object:window];
            [center addObserver:self selector:@selector(windowKeyChanged:)
                name:NSWindowDidResignKeyNotification object:window];
        }
        [self focusChanged:NO];
    }
    [super viewWillMoveToWindow:window];
}
- (void)windowKeyChanged:(NSNotification *)note
{
    [self focusChanged:[note.name isEqualToString:NSWindowDidBecomeKeyNotification] &&
        self.window.firstResponder == self];
}
- (void)viewDidMoveToWindow
{
    [super viewDidMoveToWindow];
    if (!_terminalView) return;
    [self fitGrid];
    boxrig_ui_view_set_visible(_terminalView, self.window && !self.isHiddenOrHasHiddenAncestor);
    [self focusChanged:self.window.isKeyWindow && self.window.firstResponder == self];
}
- (void)viewDidHide
{
    [super viewDidHide];
    if (_terminalView) boxrig_ui_view_set_visible(_terminalView, false);
}
- (void)viewDidUnhide
{
    [super viewDidUnhide];
    if (_terminalView && self.window) boxrig_ui_view_set_visible(_terminalView, true);
}
- (void)viewDidChangeBackingProperties { [super viewDidChangeBackingProperties]; [self fitGrid]; }
- (void)advanceAnimation:(uint64_t)generation
{
    if (_animation) boxrig_ui_animation_runtime_dispatch(_animation, generation);
}
- (BOOL)refresh
{
    if (!_terminalView || boxrig_ui_model_synchronize(boxrig_ui_view_model(_terminalView)) != BOXRIG_UI_OK) return NO;
    [self drainInput];
    self.needsDisplay = YES;
    return YES;
}
- (CGImageRef)copyTerminalImage
{
    if (!_renderer || boxrig_coregraphics_render(_renderer, _terminalView, _composition, false) != BOXRIG_RENDERER_OK)
        return NULL;
    return boxrig_coregraphics_copy_image(_renderer);
}
- (void)drawRect:(NSRect)dirty
{
    if (!_terminalView) return;
    boxrig_rgb background = {0};
    boxrig_terminal_get_dynamic_color(_terminal, BOXRIG_DYNAMIC_COLOR_BACKGROUND, &background);
    CGContextRef cg = NSGraphicsContext.currentContext.CGContext;
    CGContextSetRGBFillColor(cg, background.red / 255., background.green / 255., background.blue / 255., 1);
    CGContextFillRect(cg, dirty);
    CGImageRef image = [self copyTerminalImage];
    if (!image) return;
    boxrig_ui_layout_result layout = {0};
    boxrig_ui_view_get_layout(_terminalView, &layout);
    CGFloat scale = _metrics.output_scale;
    CGFloat height = CGImageGetHeight(image) / scale;
    CGRect target = CGRectMake(layout.origin_x / (scale * BOXRIG_UI_FIXED_ONE),
        NSMaxY(self.bounds) - height - layout.origin_y / (scale * BOXRIG_UI_FIXED_ONE),
        CGImageGetWidth(image) / scale, height);
    CGContextDrawImage(cg, target, image);
    CGImageRelease(image);
}

- (BOOL)acceptsFirstResponder { return _terminalView != NULL; }
- (void)signalOutput
{
    if (_outputReady) _outputReady();
}
- (void)focusChanged:(BOOL)focused
{
    if (!_terminalView || _focused == focused) return;
    _focused = focused;
    if (!focused) [self unmarkText];
    boxrig_focus_event event = {focused};
    boxrig_ui_view_set_focused(_terminalView, focused);
    boxrig_composition_focus_changed(_composition, focused);
    boxrig_terminal_send_focus(_terminal, &event);
    [self signalOutput];
    [self refresh];
}
- (BOOL)becomeFirstResponder { [self focusChanged:self.window.isKeyWindow]; return YES; }
- (BOOL)resignFirstResponder { [self focusChanged:NO]; return YES; }

- (void)enqueueCommit:(NSData *)data
{
    BoxrigInput *input = [BoxrigInput new];
    input->commit = YES;
    input->bytes = data;
    [_inputs addObject:input];
}

- (void)sendKey:(boxrig_key_event)key
{
    if (!_terminal) return;
    BoxrigInput *input = [BoxrigInput new];
    input->key = key;
    if (key.text_length) input->bytes = [NSData dataWithBytes:key.text length:key.text_length];
    [_inputs addObject:input];
    [self drainInput];
    [self signalOutput];
}

/* A commit is queued behind any unfinished bracketed paste. A blocked
 * chunk keeps its exact UTF-8 offset until the transport frees space. */
- (void)drainInput
{
    while (_inputs.count) {
        BoxrigInput *item = _inputs.firstObject;
        boxrig_status status;
        if (item->paste) {
            boxrig_paste_event paste = {.phase = item->phase};
            if (item->phase == BOXRIG_PASTE_CHUNK) {
                paste.text = (const char *)item->bytes.bytes + item->offset;
                paste.text_length = boxrig_input_text_chunk_length(paste.text,
                    item->bytes.length - item->offset, item->chunk);
            }
            status = boxrig_terminal_send_paste(_terminal, &paste);
            if (status == BOXRIG_STATUS_LIMIT_EXCEEDED && paste.text_length > 4) {
                item->chunk = paste.text_length / 2;
                continue;
            }
            if (status == BOXRIG_STATUS_OK && item->phase != BOXRIG_PASTE_END) {
                item->offset += paste.text_length;
                item->phase = item->offset < item->bytes.length ? BOXRIG_PASTE_CHUNK : BOXRIG_PASTE_END;
                continue;
            }
            if (status != BOXRIG_STATUS_OK && status != BOXRIG_STATUS_WOULD_BLOCK &&
                item->phase == BOXRIG_PASTE_CHUNK) {
                item->phase = BOXRIG_PASTE_END;
                continue;
            }
        } else if (item->commit) {
            status = boxrig_terminal_send_text(_terminal, item->bytes.bytes, item->bytes.length);
        } else {
            item->key.text = item->bytes.bytes;
            if (_prepareKey) _prepareKey(&item->key);
            status = boxrig_terminal_send_key(_terminal, &item->key);
        }
        if (status == BOXRIG_STATUS_WOULD_BLOCK) break;
        [_inputs removeObjectAtIndex:0];
    }
}

- (void)keyDown:(NSEvent *)event
{
    if (!_terminal) return;
    if (event.modifierFlags & NSEventModifierFlagCommand) {
        if (![self performKeyEquivalent:event]) [super keyDown:event];
        return;
    }
    NSString *name = event.charactersIgnoringModifiers;
    unichar c = name.length == 1 ? [name characterAtIndex:0] : 0;
    boxrig_key_event key = {.key = special_key(c), .modifiers = modifiers(event),
        .action = event.isARepeat ? BOXRIG_KEY_REPEAT : BOXRIG_KEY_PRESS};
    if (!self.hasMarkedText && (key.key != BOXRIG_KEY_NONE ||
        ((key.modifiers & (BOXRIG_MODIFIER_CONTROL | BOXRIG_MODIFIER_ALT)) && c))) {
        NSData *text = [name dataUsingEncoding:NSUTF8StringEncoding];
        if (key.key == BOXRIG_KEY_NONE) {
            key.codepoint = c;
            key.text = text.bytes;
            key.text_length = text.length;
        }
        [self sendKey:key];
    } else {
        [self interpretKeyEvents:@[event]];
    }
}

- (void)keyUp:(NSEvent *)event
{
    NSString *name = event.charactersIgnoringModifiers;
    if (!_terminal || self.hasMarkedText || name.length != 1 || modifiers(event) & BOXRIG_MODIFIER_SUPER) return;
    unichar c = [name characterAtIndex:0];
    boxrig_key_event key = {.key = special_key(c), .modifiers = modifiers(event), .action = BOXRIG_KEY_RELEASE};
    if (key.key == BOXRIG_KEY_NONE) key.codepoint = c;
    [self sendKey:key];
}

- (BOOL)performKeyEquivalent:(NSEvent *)event
{
    if (_terminal && (modifiers(event) == BOXRIG_MODIFIER_SUPER)) {
        NSString *letter = event.charactersIgnoringModifiers.lowercaseString;
        if ([letter isEqualToString:@"c"]) { [self copy:nil]; return YES; }
        if ([letter isEqualToString:@"v"]) { [self paste:nil]; return YES; }
    }
    return [super performKeyEquivalent:event];
}

- (NSString *)selectionString
{
    boxrig_text_snapshot *snapshot = NULL;
    if (!_terminalView || boxrig_ui_view_create_selection_snapshot(_terminalView, &snapshot) != BOXRIG_UI_OK) return nil;
    size_t length;
    const uint8_t *bytes = boxrig_text_snapshot_data(snapshot, &length);
    NSString *text = [[NSString alloc] initWithBytes:bytes length:length encoding:NSUTF8StringEncoding];
    boxrig_text_snapshot_destroy(snapshot);
    return text;
}

- (void)copy:(id)sender
{
    (void)sender;
    NSString *text = [self selectionString];
    if (!text.length) return;
    NSPasteboard *board = _pasteboard;
    [board clearContents];
    [board setString:text forType:NSPasteboardTypeString];
}

- (void)paste:(id)sender
{
    (void)sender;
    if (!_terminal || self.hasMarkedText) return;
    NSString *text = [_pasteboard stringForType:NSPasteboardTypeString];
    NSData *source = [text dataUsingEncoding:NSUTF8StringEncoding];
    size_t length;
    char *bytes;
    if (!source.length || boxrig_input_text_normalize_utf8(source.bytes, source.length,
        BOXRIG_UI_COPY_CAPACITY_DEFAULT, &bytes, &length)) return;
    BoxrigInput *input = [BoxrigInput new];
    input->paste = YES;
    input->chunk = 4096;
    input->bytes = [NSData dataWithBytesNoCopy:bytes length:length freeWhenDone:YES];
    [_inputs addObject:input];
    [self drainInput];
    [self signalOutput];
}

- (void)insertText:(id)string
{
    [self insertText:string replacementRange:NSMakeRange(NSNotFound, 0)];
}

- (void)insertText:(id)string replacementRange:(NSRange)replacement
{
    /* A terminal has no editable backing document outside its marked range. */
    if (!_composition || (replacement.location != NSNotFound && replacement.length && !self.hasMarkedText)) return;
    NSString *text = [string isKindOfClass:NSAttributedString.class] ? [string string] : string;
    NSData *bytes = [text dataUsingEncoding:NSUTF8StringEncoding];
    boxrig_composition_event event = {.type = BOXRIG_COMPOSITION_COMMIT,
        .text = bytes.bytes, .text_length = bytes.length};
    if (boxrig_composition_apply_event(_composition, &event) != BOXRIG_COMPOSITION_OK) return;
    _marked = nil;
    [self drainInput];
    [self signalOutput];
    [self refresh];
}

- (void)setMarkedText:(id)string selectedRange:(NSRange)selection replacementRange:(NSRange)replacement
{
    if (!_composition) return;
    NSAttributedString *value = [string isKindOfClass:NSAttributedString.class] ?
        string : [[NSAttributedString alloc] initWithString:string];
    if (!value.length) { [self unmarkText]; return; }
    if (replacement.location != NSNotFound) {
        if (!validRange(replacement, _marked.length)) return;
        if (_marked) {
            NSMutableAttributedString *copy = [_marked mutableCopy];
            [copy replaceCharactersInRange:replacement withAttributedString:value];
            value = copy;
            if (selection.location != NSNotFound) selection.location += replacement.location;
        }
    }
    if (!validRange(selection, value.length)) selection = NSMakeRange(value.length, 0);
    NSData *bytes = [value.string dataUsingEncoding:NSUTF8StringEncoding];
    size_t start = [[value.string substringToIndex:selection.location] lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
    size_t end = [[value.string substringToIndex:NSMaxRange(selection)] lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
    if (!bytes || end < start) return;
    boxrig_composition_event event = {.type = BOXRIG_COMPOSITION_PREEDIT_UPDATE,
        .text = bytes.bytes, .text_length = bytes.length, .selection_offset = start,
        .selection_length = end - start, .caret_offset = end, .caret_visible = true};
    if (boxrig_composition_apply_event(_composition, &event) != BOXRIG_COMPOSITION_OK) return;
    _marked = [value copy];
    _markedSelection = selection;
    [self refresh];
    [self.inputContext invalidateCharacterCoordinates];
}

- (void)unmarkText
{
    if (!_marked) return;
    _marked = nil;
    boxrig_composition_event cancel = {.type = BOXRIG_COMPOSITION_CANCEL};
    if (_composition) boxrig_composition_apply_event(_composition, &cancel);
    [self refresh];
}

- (void)doCommandBySelector:(SEL)selector
{
    if (selector == @selector(cancelOperation:) && self.hasMarkedText) { [self unmarkText]; return; }
    if (selector == @selector(insertNewline:)) [self sendKey:(boxrig_key_event){.key = BOXRIG_KEY_ENTER}];
    else if (selector == @selector(insertTab:)) [self sendKey:(boxrig_key_event){.key = BOXRIG_KEY_TAB}];
    else if (selector == @selector(deleteBackward:)) [self sendKey:(boxrig_key_event){.key = BOXRIG_KEY_BACKSPACE}];
    else [super doCommandBySelector:selector];
}
- (BOOL)hasMarkedText { return _marked.length != 0; }
- (NSRange)markedRange { return NSMakeRange(_marked ? 0 : NSNotFound, _marked.length); }
- (NSRange)selectedRange { return _marked ? _markedSelection : NSMakeRange(0, 0); }
- (NSArray<NSAttributedStringKey> *)validAttributesForMarkedText { return @[]; }
- (NSAttributedString *)attributedSubstringForProposedRange:(NSRange)range actualRange:(NSRangePointer)actual
{
    if (!_marked || !validRange(range, _marked.length)) return nil;
    if (actual) *actual = range;
    return [_marked attributedSubstringFromRange:range];
}

/* The composing document starts at UTF-16 index zero. Its grid rectangle
 * excludes any partial row above the terminal and the host's padding. */
- (NSRect)cellRectAtRow:(size_t)row column:(size_t)column count:(size_t)count
{
    boxrig_ui_layout_result layout = {0};
    boxrig_ui_view_get_layout(_terminalView, &layout);
    CGFloat unit = _metrics.output_scale * BOXRIG_UI_FIXED_ONE;
    NSSize cell = self.cellSize;
    return NSMakeRect(layout.origin_x / unit + column * cell.width,
        NSMaxY(self.bounds) - layout.origin_y / unit - (row + 1) * cell.height,
        count * cell.width, cell.height);
}

- (NSRect)firstRectForCharacterRange:(NSRange)range actualRange:(NSRangePointer)actual
{
    if (!_terminal || !self.window) return NSZeroRect;
    if (!validRange(range, _marked.length)) range = self.selectedRange;
    boxrig_cursor_view cursor;
    boxrig_terminal_get_cursor(_terminal, &cursor);
    NSRect rect = [self cellRectAtRow:cursor.row column:cursor.column count:1];
    NSRange covered = NSMakeRange(0, 0);
    boxrig_composition_view info;
    if (self.hasMarkedText && boxrig_coregraphics_render(_renderer, _terminalView, _composition, false)
        == BOXRIG_RENDERER_OK && boxrig_composition_get_view(_composition, &info) == BOXRIG_COMPOSITION_OK) {
        if (info.candidate.visible) {
            rect = [self cellRectAtRow:info.candidate.row column:info.candidate.column count:1];
            covered.location = NSMaxRange(self.selectedRange);
        }
        NSUInteger index = 0;
        for (size_t i = 0; i < info.cluster_count; i++) {
            boxrig_composition_cluster_view item;
            if (boxrig_composition_get_cluster(_composition, i, &item) != BOXRIG_COMPOSITION_OK) break;
            NSUInteger length = [[NSString alloc] initWithBytes:item.text length:item.text_length
                encoding:NSUTF8StringEncoding].length;
            NSRange span = NSMakeRange(index, length);
            index += length;
            if (!item.visible || index <= range.location) continue;
            if (range.length && span.location >= NSMaxRange(range)) break;
            NSRect cell = [self cellRectAtRow:item.row column:item.column count:item.column_count];
            if (!range.length) {
                rect = cell;
                covered = NSMakeRange(span.location, 0);
                break;
            }
            if (covered.length && NSMinY(rect) != NSMinY(cell)) break;
            rect = covered.length ? NSUnionRect(rect, cell) : cell;
            covered = covered.length ? NSUnionRange(covered, span) : span;
        }
    }
    if (actual) *actual = covered;
    return [self.window convertRectToScreen:[self convertRect:rect toView:nil]];
}

- (NSUInteger)characterIndexForPoint:(NSPoint)point
{
    if (!_marked || !self.window) return NSNotFound;
    NSPoint p = [self convertPoint:[self.window convertPointFromScreen:point] fromView:nil];
    boxrig_composition_view info;
    if (boxrig_coregraphics_render(_renderer, _terminalView, _composition, false) != BOXRIG_RENDERER_OK ||
        boxrig_composition_get_view(_composition, &info) != BOXRIG_COMPOSITION_OK) return NSNotFound;
    for (size_t i = 0; i < info.cluster_count; i++) {
        boxrig_composition_cluster_view item;
        if (boxrig_composition_get_cluster(_composition, i, &item) != BOXRIG_COMPOSITION_OK) break;
        if (!item.visible || !NSPointInRect(p,
            [self cellRectAtRow:item.row column:item.column count:item.column_count])) continue;
        return [[NSString alloc] initWithBytes:info.text length:item.text_offset encoding:NSUTF8StringEncoding].length;
    }
    return NSNotFound;
}

- (BOOL)isAccessibilityElement { return YES; }
- (NSAccessibilityRole)accessibilityRole { return NSAccessibilityTextAreaRole; }
- (NSString *)accessibilityLabel { return @"Terminal"; }
- (NSString *)accessibilitySelectedText { return [self selectionString]; }
- (id)accessibilityValue
{
    boxrig_ui_accessible_snapshot *snapshot;
    if (!_terminalView || boxrig_ui_accessible_snapshot_create(_terminalView, BOXRIG_UI_ACCESSIBLE_MAXIMUM_BYTES,
        &snapshot) != BOXRIG_UI_OK) return @"";
    NSString *text = [[NSString alloc] initWithBytes:snapshot->text length:snapshot->byte_count
        encoding:NSUTF8StringEncoding];
    boxrig_ui_accessible_snapshot_destroy(snapshot);
    return text;
}
- (NSInteger)accessibilityNumberOfCharacters { return [(NSString *)self.accessibilityValue length]; }
- (NSString *)accessibilityStringForRange:(NSRange)range
{
    NSString *text = self.accessibilityValue;
    return validRange(range, text.length) ? [text substringWithRange:range] : nil;
}

- (void)pointer:(NSEvent *)event action:(boxrig_mouse_action)action button:(boxrig_mouse_button)button
{
    if (!_terminalView) return;
    NSPoint p = [self convertPoint:event.locationInWindow fromView:nil];
    CGFloat scale = _metrics.output_scale;
    int64_t x = floor(p.x * scale), y = floor((NSMaxY(self.bounds) - p.y) * scale);
    boxrig_ui_hit_test_result hit;
    if (boxrig_ui_view_hit_test(_terminalView, x * BOXRIG_UI_FIXED_ONE, y * BOXRIG_UI_FIXED_ONE,
        &hit) != BOXRIG_UI_OK || !hit.inside_grid) return;
    uint32_t flags = modifiers(event);
    if (action == BOXRIG_MOUSE_PRESS && button == BOXRIG_MOUSE_BUTTON_LEFT &&
        (flags & BOXRIG_MODIFIER_SUPER) && _activateLink && hit.hyperlink_uri_length) {
        NSString *uri = [[NSString alloc] initWithBytes:hit.hyperlink_uri length:hit.hyperlink_uri_length
            encoding:NSUTF8StringEncoding];
        if (uri) _activateLink(uri);
        return;
    }
    if (boxrig_terminal_mouse_reporting_enabled(_terminal) && !(flags & BOXRIG_MODIFIER_SHIFT)) {
        NSUInteger pressed = NSEvent.pressedMouseButtons;
        boxrig_mouse_event mouse = {.action = action, .button = button, .modifiers = flags,
            .x = x, .y = y, .row = hit.row, .column = hit.logical_column,
            .pressed_buttons = (pressed & 1) | ((pressed & 2) << 1) | ((pressed & 4) >> 1)};
        if (action == BOXRIG_MOUSE_PRESS && button <= BOXRIG_MOUSE_BUTTON_RIGHT) mouse.click_count = event.clickCount;
        if (boxrig_terminal_send_mouse(_terminal, &mouse) == BOXRIG_STATUS_OK) [self signalOutput];
    } else if (button == BOXRIG_MOUSE_BUTTON_LEFT && action == BOXRIG_MOUSE_PRESS) {
        [self.window makeFirstResponder:self];
        boxrig_ui_selection_options options = {
            .shape = (flags & BOXRIG_MODIFIER_ALT) ? BOXRIG_UI_SELECTION_RECTANGULAR : BOXRIG_UI_SELECTION_LINEAR,
            .kind = event.clickCount >= 3 ? BOXRIG_UI_SELECTION_LINE :
                event.clickCount == 2 ? BOXRIG_UI_SELECTION_WORD : BOXRIG_UI_SELECTION_CHARACTER
        };
        _selecting = boxrig_ui_view_begin_selection_with_options(_terminalView, &options, &hit) == BOXRIG_UI_OK;
    } else if (_selecting && (action == BOXRIG_MOUSE_MOTION || action == BOXRIG_MOUSE_RELEASE)) {
        boxrig_ui_view_update_selection(_terminalView, &hit);
    }
    if (action == BOXRIG_MOUSE_RELEASE) _selecting = NO;
}

- (void)mouseDown:(NSEvent *)event { [self pointer:event action:BOXRIG_MOUSE_PRESS button:BOXRIG_MOUSE_BUTTON_LEFT]; }
- (void)mouseDragged:(NSEvent *)event { [self pointer:event action:BOXRIG_MOUSE_MOTION button:BOXRIG_MOUSE_BUTTON_NONE]; }
- (void)mouseUp:(NSEvent *)event { [self pointer:event action:BOXRIG_MOUSE_RELEASE button:BOXRIG_MOUSE_BUTTON_LEFT]; }
- (void)rightMouseDown:(NSEvent *)event { [self pointer:event action:BOXRIG_MOUSE_PRESS button:BOXRIG_MOUSE_BUTTON_RIGHT]; }
- (void)rightMouseUp:(NSEvent *)event { [self pointer:event action:BOXRIG_MOUSE_RELEASE button:BOXRIG_MOUSE_BUTTON_RIGHT]; }
- (void)otherMouseDown:(NSEvent *)event { [self pointer:event action:BOXRIG_MOUSE_PRESS button:BOXRIG_MOUSE_BUTTON_MIDDLE]; }
- (void)otherMouseUp:(NSEvent *)event { [self pointer:event action:BOXRIG_MOUSE_RELEASE button:BOXRIG_MOUSE_BUTTON_MIDDLE]; }

- (void)scrollWheel:(NSEvent *)event
{
    if (!_terminal) return;
    _wheel += event.scrollingDeltaY / (event.hasPreciseScrollingDeltas ? self.cellSize.height : 1);
    NSInteger lines = trunc(_wheel);
    _wheel -= lines;
    if (!lines) return;
    if (boxrig_terminal_mouse_reporting_enabled(_terminal) && !(modifiers(event) & BOXRIG_MODIFIER_SHIFT)) {
        for (NSInteger n = 0; n < labs(lines); n++)
            [self pointer:event action:BOXRIG_MOUSE_PRESS
                button:lines > 0 ? BOXRIG_MOUSE_BUTTON_WHEEL_UP : BOXRIG_MOUSE_BUTTON_WHEEL_DOWN];
    } else {
        NSInteger offset = (NSInteger)boxrig_terminal_viewport_offset(_terminal);
        NSInteger limit = (NSInteger)boxrig_terminal_scrollback_rows(_terminal);
        boxrig_terminal_set_viewport_offset(_terminal, MIN(limit, MAX(0, offset + lines)));
        [self refresh];
    }
}
@end
