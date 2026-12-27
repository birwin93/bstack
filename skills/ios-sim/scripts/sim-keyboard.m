// Turns one simulator's hardware keyboard off or on, as the Simulator app's I/O › Keyboard menu does. A simulator booted
// without the Simulator app counts a hardware keyboard as attached, so the on-screen keyboard never shows. sim-ui.sh's
// soft_keyboard builds and runs this. CoreSimulator is private: its device answers setHardwareKeyboardEnabled:keyboardType:error:.
//
//   sim-keyboard <udid> off|on
#import <Foundation/Foundation.h>
#import <objc/message.h>

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc != 3 || (strcmp(argv[2], "on") != 0 && strcmp(argv[2], "off") != 0)) {
            fprintf(stderr, "usage: sim-keyboard <udid> off|on\n");
            return 2;
        }
        if (![[NSBundle bundleWithPath:@"/Library/Developer/PrivateFrameworks/CoreSimulator.framework"] load]) {
            fprintf(stderr, "CoreSimulator did not load\n");
            return 1;
        }
        NSString *developer = NSProcessInfo.processInfo.environment[@"DEVELOPER_DIR"] ?: @"/Applications/Xcode.app/Contents/Developer";
        NSError *error = nil;
        id context = ((id (*)(id, SEL, id, NSError **))objc_msgSend)(NSClassFromString(@"SimServiceContext"), NSSelectorFromString(@"sharedServiceContextForDeveloperDir:error:"), developer, &error);
        id set = ((id (*)(id, SEL, NSError **))objc_msgSend)(context, NSSelectorFromString(@"defaultDeviceSetWithError:"), &error);
        NSUUID *udid = [[NSUUID alloc] initWithUUIDString:@(argv[1])];
        id device = udid ? [[set valueForKey:@"devicesByUDID"] objectForKey:udid] : nil;
        if (!device) {
            fprintf(stderr, "no simulator %s%s%s\n", argv[1], error ? ": " : "", error ? error.localizedDescription.UTF8String : "");
            return 1;
        }
        BOOL on = strcmp(argv[2], "on") == 0;
        BOOL ok = ((BOOL (*)(id, SEL, BOOL, unsigned int, NSError **))objc_msgSend)(device, NSSelectorFromString(@"setHardwareKeyboardEnabled:keyboardType:error:"), on, 0, &error);
        if (!ok) {
            fprintf(stderr, "could not turn the hardware keyboard %s: %s\n", argv[2], error.localizedDescription.UTF8String);
            return 1;
        }
        return 0;
    }
}
