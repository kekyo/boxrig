/* boxrig - Under MIT. */
#import "notifications.h"

static NSString *string(boxrig_notification_text_view text)
{
    return text.length ? [[NSString alloc] initWithBytes:text.bytes length:text.length
        encoding:NSUTF8StringEncoding] : @"";
}

@implementation BoxrigNotifications {
    boxrig_notification_dispatcher *_dispatcher;
    BoxrigSubmission _submit;
    NSMutableDictionary<NSNumber *, NSString *> *_requests;
    NSString *_prefix;
}

static bool available(void *context)
{
    return context != NULL;
}

static void cancel(void *context, uint64_t identifier)
{
    BoxrigNotifications *owner = (__bridge BoxrigNotifications *)context;
    [owner->_requests removeObjectForKey:@(identifier)];
}

static int submit_request(void *context, boxrig_notification_dispatcher *dispatcher,
    uint64_t identifier, const boxrig_notification_view *notification)
{
    (void)dispatcher;
    BoxrigNotifications *owner = (__bridge BoxrigNotifications *)context;
    UNMutableNotificationContent *content = [UNMutableNotificationContent new];
    content.title = string(notification->title);
    content.body = string(notification->body);
    NSString *suffix = notification->has_identifier ? string(notification->identifier) : NSUUID.UUID.UUIDString;
    NSString *key = [owner->_prefix stringByAppendingString:suffix];
    UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:key content:content trigger:nil];
    owner->_requests[@(identifier)] = key;
    __weak BoxrigNotifications *weak = owner;
    void (^finish)(boxrig_host_request_result) = ^(boxrig_host_request_result result) {
        BoxrigNotifications *live = weak;
        if (!live || !live->_requests[@(identifier)]) return;
        [live->_requests removeObjectForKey:@(identifier)];
        boxrig_notification_dispatcher_complete(live->_dispatcher, identifier, result);
    };
    if (owner->_submit) {
        owner->_submit(request, finish);
        return 0;
    }
    UNUserNotificationCenter *center = UNUserNotificationCenter.currentNotificationCenter;
    [center requestAuthorizationWithOptions:UNAuthorizationOptionAlert completionHandler:^(BOOL granted, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            BoxrigNotifications *live = weak;
            if (!live || !live->_requests[@(identifier)]) return;
            if (error || !granted) {
                finish(error ? BOXRIG_HOST_REQUEST_UNAVAILABLE : BOXRIG_HOST_REQUEST_DENIED);
                return;
            }
            [center addNotificationRequest:request withCompletionHandler:^(NSError *deliveryError) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    finish(deliveryError ? BOXRIG_HOST_REQUEST_UNAVAILABLE : BOXRIG_HOST_REQUEST_SUCCESS);
                });
            }];
        });
    }];
    return 0;
}

- (instancetype)initWithConsumer:(boxrig_ui_host_item_consumer *)consumer
                          policy:(const boxrig_notification_policy_config *)policy
                          submit:(BoxrigSubmission)submit
{
    self = [super init];
    if (!self) return nil;
    _submit = [submit copy];
    _prefix = NSUUID.UUID.UUIDString;
    _requests = [NSMutableDictionary dictionary];
    boxrig_notification_provider provider = {available, submit_request, cancel, (__bridge void *)self};
    if (boxrig_notification_dispatcher_create(consumer, policy, &provider, &_dispatcher)) return nil;
    return self;
}
- (BOOL)processFocused:(BOOL)focused visible:(BOOL)visible
{
    return _dispatcher && !boxrig_notification_dispatcher_process(_dispatcher, focused, visible);
}
- (void)invalidate
{
    boxrig_notification_dispatcher_destroy(_dispatcher);
    _dispatcher = NULL;
}
- (void)dealloc { [self invalidate]; }
@end
