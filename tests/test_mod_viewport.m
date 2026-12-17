// clang -framework Foundation tests/test_mod_viewport.m -o /tmp/test_mod_viewport
#import <Foundation/Foundation.h>
#import <assert.h>

@interface BaseController : NSObject
@property CGRect bounds;
@property (retain) id backgroundColor;
@property int layouts;
@end
@implementation BaseController
- (id)view { return self; }
- (id)window { return self; }
- (void)viewDidLayoutSubviews { self.layouts++; }
- (int)width { return 2 * MAX(_bounds.size.width, _bounds.size.height); }
- (int)height { return 2 * MIN(_bounds.size.width, _bounds.size.height); }
@end
@interface UIColor : NSObject
@end
@implementation UIColor
+ (id)blackColor { return @"black"; }
@end

@interface GameController : BaseController
@end
@implementation GameController
@end
@interface FloatController : NSObject
@end
@implementation FloatController
- (double)width { return 1.5; }
- (int)height { return 7; }
@end

#define MOD_VIEWPORT_CONTROLLER "GameController"
#ifndef MOD_VIEWPORT_SORTED_EDGES
#define MOD_VIEWPORT_SORTED_EDGES 1
#endif
#ifndef MOD_VIEWPORT_BLACK_BACKGROUND
#define MOD_VIEWPORT_BLACK_BACKGROUND 1
#endif
#include "../engine/modules/mod_viewport.m"

int main(void) {
    @autoreleasepool {
        BaseController *vc = [GameController new];
        BaseController *other = [BaseController new];
        other.bounds = NSMakeRect(0, 0, 400, 800);
        [other viewDidLayoutSubviews];
        assert(!other.backgroundColor && other.layouts == 1);
        assert([other width] == 1600 && [other height] == 800);
        [other release];
#if MOD_VIEWPORT_SORTED_EDGES
        Method w = class_getInstanceMethod([FloatController class], @selector(width));
        Method h = class_getInstanceMethod([FloatController class], @selector(height));
        IMP oldW = method_getImplementation(w), oldH = method_getImplementation(h);
        installSortedEdges([FloatController class]);
        assert(method_getImplementation(w) == oldW && method_getImplementation(h) == oldH);
#endif
        for (NSValue *value in @[[NSValue valueWithSize:NSMakeSize(680, 882)],
                                 [NSValue valueWithSize:NSMakeSize(840, 840)],
                                 [NSValue valueWithSize:NSMakeSize(1500, 672)]]) {
            NSSize size = value.sizeValue;
            vc.bounds = NSMakeRect(0, 0, size.width, size.height);
            [vc viewDidLayoutSubviews];
#if MOD_VIEWPORT_SORTED_EDGES
            assert([vc width] == size.width * 2 && [vc height] == size.height * 2);
#else
            assert([vc width] == MAX(size.width, size.height) * 2);
            assert([vc height] == MIN(size.width, size.height) * 2);
#endif
#if MOD_VIEWPORT_BLACK_BACKGROUND
            assert([vc.backgroundColor isEqual:@"black"]);
#else
            assert(!vc.backgroundColor);
#endif
        }
        assert(vc.layouts == 3);
        [vc release];
    }
}
