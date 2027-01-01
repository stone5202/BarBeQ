#import "Restriction.h"
#import <dlfcn.h>

@interface NSObject (MenuBarClientCore)
- (id)initWithAllowedSystemItems:(NSArray *)items allowedBundleIdentifiers:(NSArray *)bundles;
- (void)activateWithConfiguration:(id)configuration completionHandler:(void (^)(NSError *))handler;
- (void)invalidate;
@end

@implementation Restriction { id _assertion; }

+ (void)initialize {
    if (self == Restriction.class) dlopen("/System/Library/PrivateFrameworks/MenuBarClientCore.framework/MenuBarClientCore", RTLD_NOW);
}

+ (BOOL)isAvailable {
    Class configuration = NSClassFromString(@"MBAssessmentModeConfiguration"), assertion = NSClassFromString(@"MBAssessmentModeAssertion");
    return [configuration instancesRespondToSelector:@selector(initWithAllowedSystemItems:allowedBundleIdentifiers:)]
        && [assertion instancesRespondToSelector:@selector(activateWithConfiguration:completionHandler:)]
        && [assertion instancesRespondToSelector:@selector(invalidate)];
}

+ (instancetype)startWithSystemItems:(NSArray<NSNumber *> *)systemItems bundleIDs:(NSArray<NSString *> *)bundleIDs completion:(void (^)(NSError *))completion {
    if (!self.isAvailable) return nil;
    @try {
        id configuration = [[NSClassFromString(@"MBAssessmentModeConfiguration") alloc] initWithAllowedSystemItems:systemItems allowedBundleIdentifiers:bundleIDs];
        Restriction *restriction = [self new];
        restriction->_assertion = [NSClassFromString(@"MBAssessmentModeAssertion") new];
        if (!configuration || !restriction->_assertion) return nil;
        [restriction->_assertion activateWithConfiguration:configuration completionHandler:^(NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{ completion(error); });
        }];
        return restriction;
    } @catch (NSException *exception) { return nil; }
}

- (void)stop {
    @try { [_assertion invalidate]; } @catch (NSException *exception) {}
    _assertion = nil;
}
@end
