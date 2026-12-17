// Opt in per controller. Never replace inherited methods on the superclass.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>

@protocol ViewportSurface
- (void)setBackgroundColor:(id)color;
@end

static id viewportGet(id object, SEL selector) {
    return ((id (*)(id, SEL))objc_msgSend)(object, selector);
}

#if MOD_VIEWPORT_SORTED_EDGES
// Some engines report the long edge as width even for portrait windows.
// Reorder the original scaled values without guessing the render scale.
static int (*longEdge)(id, SEL), (*shortEdge)(id, SEL);

static int dimension(id controller, SEL selector) {
    id view = viewportGet(controller, @selector(view));
    CGRect bounds = ((CGRect (*)(id, SEL))objc_msgSend)(view, @selector(bounds));
    BOOL landscape = bounds.size.width >= bounds.size.height;
    if ((selector == @selector(width)) == landscape)
        return longEdge(controller, @selector(width));
    return shortEdge(controller, @selector(height));
}

static void installSortedEdges(Class cls) {
    Method w = class_getInstanceMethod(cls, @selector(width));
    Method h = class_getInstanceMethod(cls, @selector(height));
    if (!w || !h) return;
    if (method_getTypeEncoding(w)[0] != @encode(int)[0] ||
        method_getTypeEncoding(h)[0] != @encode(int)[0]) return;
    longEdge = (void *)method_getImplementation(w);
    shortEdge = (void *)method_getImplementation(h);
    class_replaceMethod(cls, @selector(width), (IMP)dimension, method_getTypeEncoding(w));
    class_replaceMethod(cls, @selector(height), (IMP)dimension, method_getTypeEncoding(h));
}
#endif

#if MOD_VIEWPORT_BLACK_BACKGROUND
static void (*layout)(id, SEL);

static void layoutWindow(id controller, SEL selector) {
    layout(controller, selector);
    id view = viewportGet(controller, @selector(view));
    id black = viewportGet(objc_getClass("UIColor"), @selector(blackColor));
    // Cover gaps during live resizing or when Metal cannot match the aspect.
    [(id<ViewportSurface>)view setBackgroundColor:black];
    [(id<ViewportSurface>)viewportGet(view, @selector(window)) setBackgroundColor:black];
}
#endif

__attribute__((constructor))
static void init_viewport(void) {
    Class cls = objc_getClass(MOD_VIEWPORT_CONTROLLER);
    if (!cls || !class_getInstanceMethod(cls, @selector(view))) return;
#if MOD_VIEWPORT_SORTED_EDGES
    installSortedEdges(cls);
#endif
#if MOD_VIEWPORT_BLACK_BACKGROUND
    SEL sel = @selector(viewDidLayoutSubviews);
    Method m = class_getInstanceMethod(cls, sel);
    if (!m || method_getTypeEncoding(m)[0] != @encode(void)[0]) return;
    layout = (void *)method_getImplementation(m);
    class_replaceMethod(cls, sel, (IMP)layoutWindow, method_getTypeEncoding(m));
#endif
}
