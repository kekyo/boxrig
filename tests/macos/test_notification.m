/* The test provider captures the native request without asking for OS permission. */
#import "notifications.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>

static uint64_t now(void *context)
{
    (void)context;
    return 100;
}

int main(void)
{
    @autoreleasepool {
        boxrig_terminal_config config = boxrig_terminal_config_default();
        boxrig_terminal *terminal;
        boxrig_ui_model *model;
        boxrig_ui_host_item_consumer *consumer;
        assert(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
        assert(boxrig_ui_model_create(terminal, &model) == BOXRIG_UI_OK);
        assert(boxrig_ui_host_item_consumer_create(model, &consumer) == BOXRIG_UI_OK);
        for (int allow = 0; allow < 2; allow++) {
            boxrig_notification_policy_config policy = boxrig_notification_policy_config_default(now, NULL);
            policy.allow_notifications = allow;
            __block NSUInteger called = 0;
            BoxrigNotifications *notifications = [[BoxrigNotifications alloc] initWithConsumer:consumer
                policy:&policy submit:^(UNNotificationRequest *request, void (^done)(boxrig_host_request_result)) {
                    assert([request.content.title isEqualToString:@"日本語"]);
                    called++;
                    done(BOXRIG_HOST_REQUEST_SUCCESS);
                }];
            assert(notifications);
            const char input[] = "\033]99;i=a;日本語\033\\";
            size_t consumed;
            assert(boxrig_terminal_feed(terminal, (const uint8_t *)input, sizeof(input)-1, &consumed) == BOXRIG_STATUS_OK);
            assert([notifications processFocused:NO visible:YES]);
            assert(called == (NSUInteger)allow);
            boxrig_host_item item;
            assert(!boxrig_ui_host_item_consumer_peek(consumer, &item));
            [notifications invalidate];
        }
        boxrig_ui_host_item_consumer_destroy(consumer);
        boxrig_ui_model_destroy(model);
        boxrig_terminal_destroy(terminal);
        puts("PASS macOS notification permission and native request content");
    }
    return 0;
}
