/* boxrig - Under MIT. */
#ifndef BOXRIG_MACOS_H
#define BOXRIG_MACOS_H

#include <boxrig/coregraphics.h>
#include <boxrig/session.h>

#ifdef __OBJC__
#import <AppKit/AppKit.h>

/** AppKit terminal component. Use on the main thread, under ARC. */
@interface BoxrigTerminalView : NSView <NSTextInputClient>

/**
 * Acquires layout authority and fits the grid to the frame in points.
 * @param frame Initial frame in the parent view.
 * @param model Borrowed model, valid until invalidate.
 * @param session Optional borrowed session for the same terminal. The host
 * dispatches its transport. Without a session the component resizes the core.
 * @return A live component or nil if the model or metrics cannot be attached.
 */
- (instancetype)initWithFrame:(NSRect)frame model:(boxrig_ui_model *)model
                      session:(boxrig_session *)session;
- (instancetype)initWithFrame:(NSRect)frame NS_UNAVAILABLE;
- (instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

/** Borrowed view for selection, annotations and presentation policy. */
@property(nonatomic, readonly) boxrig_ui_view *terminalView;
/** Current size of a grid cell in AppKit points. */
@property(nonatomic, readonly) NSSize cellSize;
/** Pasteboard used by copy and paste actions. Defaults to the general pasteboard. */
@property(nonatomic, strong) NSPasteboard *pasteboard;
/** Synchronous signal to schedule a transport write, never to destroy the component. */
@property(nonatomic, copy) void (^outputReady)(void);
/** Receives a Command-clicked, untrusted OSC 8 URI. The host chooses the policy. */
@property(nonatomic, copy) void (^activateLink)(NSString *uri);
/** Optional callback to refresh channel-specific key state before encoding. */
@property(nonatomic, copy) void (^prepareKey)(const boxrig_key_event *key);

/**
 * Synchronizes the model and requests presentation after incoming data.
 * @return YES if the model is current and display has been scheduled.
 */
- (BOOL)refresh;
/**
 * Renders pending changes and returns the terminal grid without window chrome.
 * @return An owned image or NULL. Release the image with CGImageRelease.
 */
- (CGImageRef)copyTerminalImage CF_RETURNS_RETAINED;
/** Copies the selection to the configured pasteboard. @param sender AppKit action sender. */
- (void)copy:(id)sender;
/** Queues a normalized paste. @param sender AppKit action sender. */
- (void)paste:(id)sender;
/** Detaches callbacks and releases the view before the borrowed model is destroyed. */
- (void)invalidate;
@end
#endif
#endif
