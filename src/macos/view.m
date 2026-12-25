/* boxrig - Under MIT. */
#import <boxrig/macos.h>
#include <math.h>
#include <time.h>

@interface BoxrigTerminalView ()
@property(nonatomic, strong) NSTimer *blinkTimer;
- (void)advanceAnimation:(uint64_t)generation;
@end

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
    BOOL _selecting;
}

- (instancetype)initWithFrame:(NSRect)frame model:(boxrig_ui_model *)model session:(boxrig_session *)session
{
    self = [super initWithFrame:frame];
    if (!self || !model) return nil;
    _terminal = boxrig_ui_model_terminal(model);
    if (session && boxrig_session_terminal(session) != _terminal) return nil;
    _session = session;
    boxrig_ui_view_config config = boxrig_ui_view_config_default();
    boxrig_ui_animation_scheduler scheduler = {(__bridge void *)self, read_time, reserve_timer, cancel_timer};
    if (boxrig_ui_view_create(model, &config, &_terminalView) != BOXRIG_UI_OK ||
        boxrig_ui_view_acquire_layout_authority(_terminalView) != BOXRIG_UI_OK ||
        boxrig_ui_animation_runtime_create(&scheduler, &_animation) != BOXRIG_UI_OK ||
        boxrig_ui_animation_runtime_attach(_animation, _terminalView) != BOXRIG_UI_OK ||
        boxrig_composition_create(_terminal, boxrig_composition_limits_default(), &_composition) != BOXRIG_COMPOSITION_OK ||
        boxrig_ui_view_set_frame_request_callback(_terminalView, request_frame, (__bridge void *)self) != BOXRIG_UI_OK)
        return nil;
    (void)boxrig_ui_view_set_grid_alignment(_terminalView, BOXRIG_UI_GRID_TOP);
    if (![self fitGrid]) return nil;
    return self;
}

- (void)invalidate
{
    if (!_terminalView) return;
    self.outputReady = nil;
    self.prepareKey = nil;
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
- (void)viewDidMoveToWindow { [super viewDidMoveToWindow]; [self fitGrid]; }
- (void)viewDidChangeBackingProperties { [super viewDidChangeBackingProperties]; [self fitGrid]; }
- (void)advanceAnimation:(uint64_t)generation
{
    if (_animation) boxrig_ui_animation_runtime_dispatch(_animation, generation);
}
- (BOOL)refresh
{
    if (!_terminalView || boxrig_ui_model_synchronize(boxrig_ui_view_model(_terminalView)) != BOXRIG_UI_OK) return NO;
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
    if (!_terminalView) return;
    boxrig_focus_event event = {focused};
    boxrig_ui_view_set_focused(_terminalView, focused);
    boxrig_composition_focus_changed(_composition, focused);
    boxrig_terminal_send_focus(_terminal, &event);
    [self signalOutput];
    [self refresh];
}
- (BOOL)becomeFirstResponder { [self focusChanged:YES]; return YES; }
- (BOOL)resignFirstResponder { [self focusChanged:NO]; return YES; }

- (void)sendKey:(boxrig_key_event)key
{
    if (!_terminal) return;
    if (_prepareKey) _prepareKey(&key);
    if (boxrig_terminal_send_key(_terminal, &key) == BOXRIG_STATUS_OK) [self signalOutput];
}

- (void)keyDown:(NSEvent *)event
{
    if (!_terminal) return;
    NSString *name = event.charactersIgnoringModifiers;
    if (event.modifierFlags & NSEventModifierFlagCommand) { [super keyDown:event]; return; }
    unichar c = name.length == 1 ? [name characterAtIndex:0] : 0;
    boxrig_key_event key = {.key = special_key(c), .modifiers = modifiers(event),
        .action = event.isARepeat ? BOXRIG_KEY_REPEAT : BOXRIG_KEY_PRESS};
    if (key.key != BOXRIG_KEY_NONE || ((key.modifiers & BOXRIG_MODIFIER_CONTROL) && c)) {
        if (key.key == BOXRIG_KEY_NONE) key.codepoint = c;
        [self sendKey:key];
    } else {
        [self interpretKeyEvents:@[event]];
    }
}

- (void)insertText:(id)string
{
    NSString *text = [string isKindOfClass:NSAttributedString.class] ? [string string] : string;
    NSData *bytes = [text dataUsingEncoding:NSUTF8StringEncoding];
    if (_terminal && bytes.length && boxrig_terminal_send_text(_terminal, bytes.bytes, bytes.length) == BOXRIG_STATUS_OK)
        [self signalOutput];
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
