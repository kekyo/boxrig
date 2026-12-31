/* boxrig - Under MIT. */
#import <UserNotifications/UserNotifications.h>
#include <boxrig/ui/notification_dispatch.h>

/* Completion runs on the UI thread. The OS provider is used when submit is nil. */
typedef void (^BoxrigSubmission)(UNNotificationRequest *, void (^)(boxrig_host_request_result));
@interface BoxrigNotifications : NSObject
- (instancetype)initWithConsumer:(boxrig_ui_host_item_consumer *)consumer
                          policy:(const boxrig_notification_policy_config *)policy
                          submit:(BoxrigSubmission)submit;
- (BOOL)processFocused:(BOOL)focused visible:(BOOL)visible;
- (void)invalidate;
@end
