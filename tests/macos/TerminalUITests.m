/* Exercise the native event loop and the user-visible accessible value. */
#import <XCTest/XCTest.h>

@interface TerminalUITests : XCTestCase
@end

@implementation TerminalUITests
- (void)expectText:(NSString *)text inTerminal:(XCUIElement *)terminal
{
    NSPredicate *visible = [NSPredicate predicateWithFormat:@"value CONTAINS %@", text];
    [self expectationForPredicate:visible evaluatedWithObject:terminal handler:nil];
    [self waitForExpectationsWithTimeout:15 handler:nil];
}

- (void)testShellInteraction
{
    self.continueAfterFailure = NO;
    XCUIApplication *app = [XCUIApplication new];
    app.launchArguments = @[@"--", @"/bin/zsh", @"-f", @"-c",
        @"stty -echo; echo READY; read -r word; echo received-$word; read -r more"];
    [app launch];
    XCUIElement *terminal = app.textViews.firstMatch;
    XCTAssertTrue([terminal waitForExistenceWithTimeout:15]);
    [self expectText:@"READY" inTerminal:terminal];
    [terminal typeText:@"boxrig"];
    [terminal typeKey:XCUIKeyboardKeyReturn modifierFlags:0];
    [self expectText:@"received-boxrig" inTerminal:terminal];
    [terminal typeKey:@"w" modifierFlags:XCUIKeyModifierCommand];
    XCTAssertTrue([app waitForState:XCUIApplicationStateNotRunning timeout:15]);
}
@end
