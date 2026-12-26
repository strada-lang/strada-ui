#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>
#import <objc/runtime.h>
#include <string.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <stdio.h>

typedef void (*swv_menu_cb_t)(const char *action_id, void *arg);
typedef int  (*swv_close_cb_t)(void *arg);
typedef void (*swv_drop_cb_t)(const char *paths_nl, void *arg);
typedef void (*swv_tray_cb_t)(int tray_id, void *arg);
typedef void (*swv_theme_cb_t)(int is_dark, void *arg);

/* ============================================================================
 * Menu bar helper
 * ============================================================================ */

@interface StradaMenuTarget : NSObject
@property (nonatomic, assign) swv_menu_cb_t callback;
@property (nonatomic, assign) void *userArg;
- (void)handleMenuItem:(NSMenuItem *)sender;
@end

@implementation StradaMenuTarget
- (void)handleMenuItem:(NSMenuItem *)sender {
    if (!self.callback) return;
    NSString *act = (NSString *)[sender representedObject];
    if (act) {
        self.callback([act UTF8String], self.userArg);
    }
}
@end

static NSMenu *g_root_menu = nil;
static NSMenu *g_cur_submenu = nil;
static NSMenu *g_windows_menu = nil;
static StradaMenuTarget *g_menu_target = nil;

extern "C" void swv_app_activate(void) {
    NSApplication *app = [NSApplication sharedApplication];
    if (!app) return;
    [app setActivationPolicy:NSApplicationActivationPolicyRegular];
    if ([app respondsToSelector:@selector(activate)]) {
        [app performSelector:@selector(activate)];
    } else {
        #pragma clang diagnostic push
        #pragma clang diagnostic ignored "-Wdeprecated-declarations"
        [app activateIgnoringOtherApps:YES];
        #pragma clang diagnostic pop
    }
    NSArray *wins = [app windows];
    if (wins && [wins count] > 0) {
        NSWindow *w = [wins objectAtIndex:0];
        [w makeKeyAndOrderFront:nil];
    }
}

extern "C" void swv_menu_begin(const char *app_name, swv_menu_cb_t cb, void *arg) {
    @autoreleasepool {
        NSString *appTitle = (app_name && app_name[0])
            ? [NSString stringWithUTF8String:app_name]
            : [[NSProcessInfo processInfo] processName];

        if (g_menu_target) {
#if !__has_feature(objc_arc)
            [g_menu_target release];
#endif
            g_menu_target = nil;
        }
        g_menu_target = [[StradaMenuTarget alloc] init];
        g_menu_target.callback = cb;
        g_menu_target.userArg = arg;

#if !__has_feature(objc_arc)
        if (g_root_menu) [g_root_menu release];
#endif
        g_root_menu = [[NSMenu alloc] initWithTitle:@""];
        g_cur_submenu = nil;
        g_windows_menu = nil;

        NSMenuItem *appMenuItem = [[NSMenuItem alloc] initWithTitle:appTitle action:nil keyEquivalent:@""];
        [g_root_menu addItem:appMenuItem];

        NSMenu *appMenu = [[NSMenu alloc] initWithTitle:appTitle];
        NSMenuItem *aboutItem = [[NSMenuItem alloc] initWithTitle:[@"About " stringByAppendingString:appTitle]
                                                           action:@selector(orderFrontStandardAboutPanel:)
                                                    keyEquivalent:@""];
        [aboutItem setTarget:NSApp];
        [appMenu addItem:aboutItem];
        [appMenu addItem:[NSMenuItem separatorItem]];

        NSMenuItem *hideItem = [[NSMenuItem alloc] initWithTitle:[@"Hide " stringByAppendingString:appTitle]
                                                          action:@selector(hide:)
                                                   keyEquivalent:@"h"];
        [hideItem setTarget:NSApp];
        [appMenu addItem:hideItem];

        NSMenuItem *hideOthers = [[NSMenuItem alloc] initWithTitle:@"Hide Others"
                                                            action:@selector(hideOtherApplications:)
                                                     keyEquivalent:@"h"];
        [hideOthers setKeyEquivalentModifierMask:(NSEventModifierFlagOption | NSEventModifierFlagCommand)];
        [hideOthers setTarget:NSApp];
        [appMenu addItem:hideOthers];

        NSMenuItem *showAll = [[NSMenuItem alloc] initWithTitle:@"Show All"
                                                         action:@selector(unhideAllApplications:)
                                                  keyEquivalent:@""];
        [showAll setTarget:NSApp];
        [appMenu addItem:showAll];
        [appMenu addItem:[NSMenuItem separatorItem]];

        NSMenuItem *quitItem = [[NSMenuItem alloc] initWithTitle:[@"Quit " stringByAppendingString:appTitle]
                                                          action:@selector(terminate:)
                                                   keyEquivalent:@"q"];
        [quitItem setTarget:NSApp];
        [appMenu addItem:quitItem];

        [appMenuItem setSubmenu:appMenu];
#if !__has_feature(objc_arc)
        [aboutItem release];
        [hideItem release];
        [hideOthers release];
        [showAll release];
        [quitItem release];
        [appMenu release];
        [appMenuItem release];
#endif
    }
}

extern "C" void swv_menu_add_menu(const char *title) {
    if (!g_root_menu) return;
    @autoreleasepool {
        NSString *t = (title && title[0]) ? [NSString stringWithUTF8String:title] : @"Menu";
        NSMenuItem *topItem = [[NSMenuItem alloc] initWithTitle:t action:nil keyEquivalent:@""];
        NSMenu *sub = [[NSMenu alloc] initWithTitle:t];
        [topItem setSubmenu:sub];
        [g_root_menu addItem:topItem];
        g_cur_submenu = sub;
        if ([t isEqualToString:@"Window"]) {
            g_windows_menu = sub;
        }
#if !__has_feature(objc_arc)
        [sub release];
        [topItem release];
#endif
    }
}

extern "C" void swv_menu_add_separator(void) {
    if (!g_cur_submenu) return;
    @autoreleasepool {
        [g_cur_submenu addItem:[NSMenuItem separatorItem]];
    }
}

extern "C" void swv_menu_add_item(const char *title, const char *action_id,
                                  const char *key_equiv, unsigned int mods) {
    if (!g_cur_submenu) return;
    @autoreleasepool {
        NSString *t = title ? [NSString stringWithUTF8String:title] : @"Item";
        NSString *act = action_id ? [NSString stringWithUTF8String:action_id] : @"";
        NSString *ke = key_equiv ? [NSString stringWithUTF8String:key_equiv] : @"";
        if (([ke length] == 2 || [ke length] == 3) && ([ke characterAtIndex:0] == 'f' || [ke characterAtIndex:0] == 'F')) {
            BOOL digits = YES;
            for (NSUInteger idx = 1; idx < [ke length]; idx++) {
                unichar ch = [ke characterAtIndex:idx];
                if (ch < '0' || ch > '9') { digits = NO; break; }
            }
            int fnum = digits ? atoi([[ke substringFromIndex:1] UTF8String]) : 0;
            if (fnum >= 1 && fnum <= 12) {
                ke = [NSString stringWithFormat:@"%C", (unichar)(NSF1FunctionKey + (fnum - 1))];
            }
        }

        SEL sel = nil;
        id target = g_menu_target;
        if ([act isEqualToString:@"std:undo"])           { sel = @selector(undo:); target = nil; }
        else if ([act isEqualToString:@"std:redo"])      { sel = @selector(redo:); target = nil; }
        else if ([act isEqualToString:@"std:cut"])       { sel = @selector(cut:); target = nil; }
        else if ([act isEqualToString:@"std:copy"])      { sel = @selector(copy:); target = nil; }
        else if ([act isEqualToString:@"std:paste"])     { sel = @selector(paste:); target = nil; }
        else if ([act isEqualToString:@"std:selectAll"]) { sel = @selector(selectAll:); target = nil; }
        else if ([act isEqualToString:@"std:close"])     { sel = @selector(performClose:); target = nil; }
        else if ([act isEqualToString:@"std:minimize"])  { sel = @selector(performMiniaturize:); target = nil; }
        else if ([act isEqualToString:@"std:zoom"])      { sel = @selector(performZoom:); target = nil; }
        else if ([act isEqualToString:@"std:about"])     { sel = @selector(orderFrontStandardAboutPanel:); target = NSApp; }
        else if ([act isEqualToString:@"std:quit"])      { sel = @selector(terminate:); target = NSApp; }
        else {
            sel = @selector(handleMenuItem:);
            target = g_menu_target;
        }

        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:t action:sel keyEquivalent:ke];
        [item setTarget:target];
        if (sel == @selector(handleMenuItem:)) {
            [item setRepresentedObject:act];
        }
        if ([ke length] > 0) {
            NSEventModifierFlags mask = 0;
            if (mods & 1) mask |= NSEventModifierFlagCommand;
            if (mods & 2) mask |= NSEventModifierFlagShift;
            if (mods & 4) mask |= NSEventModifierFlagOption;
            if (mods & 8) mask |= NSEventModifierFlagControl;
            if (mask != 0) [item setKeyEquivalentModifierMask:mask];
        }
        [g_cur_submenu addItem:item];
#if !__has_feature(objc_arc)
        [item release];
#endif
    }
}

extern "C" void swv_menu_commit(void) {
    if (!g_root_menu) return;
    @autoreleasepool {
        [NSApp setMainMenu:g_root_menu];
        if (g_windows_menu) {
            [NSApp setWindowsMenu:g_windows_menu];
        }
        swv_app_activate();
    }
}

extern "C" int swv_app_set_icon(const char *path) {
    if (!path || !path[0]) return 0;
    @autoreleasepool {
        NSString *p = [NSString stringWithUTF8String:path];
        if (!p) return 0;
        NSImage *img = [[NSImage alloc] initWithContentsOfFile:p];
        if (!img) return 0;
        [[NSApplication sharedApplication] setApplicationIconImage:img];
#if !__has_feature(objc_arc)
        [img release];
#endif
        return 1;
    }
}

/* ============================================================================
 * WKUIDelegate (alert / confirm / prompt / runOpenPanel)
 * ============================================================================ */

@interface StradaWebViewUIDelegate : NSObject <WKUIDelegate>
@property (nonatomic, assign) NSWindow *hostWindow;
@end

@implementation StradaWebViewUIDelegate

- (void)webView:(WKWebView *)webView
runJavaScriptAlertPanelWithMessage:(NSString *)message
initiatedByFrame:(WKFrameInfo *)frame
completionHandler:(void (^)(void))completionHandler {
    (void)webView; (void)frame;
    @autoreleasepool {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setAlertStyle:NSAlertStyleInformational];
        [alert setMessageText:message ? message : @""];
        [alert addButtonWithTitle:@"OK"];
        [alert runModal];
#if !__has_feature(objc_arc)
        [alert release];
#endif
    }
    if (completionHandler) completionHandler();
}

- (void)webView:(WKWebView *)webView
runJavaScriptConfirmPanelWithMessage:(NSString *)message
initiatedByFrame:(WKFrameInfo *)frame
completionHandler:(void (^)(BOOL result))completionHandler {
    (void)webView; (void)frame;
    BOOL ok = NO;
    @autoreleasepool {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setAlertStyle:NSAlertStyleInformational];
        [alert setMessageText:message ? message : @""];
        [alert addButtonWithTitle:@"OK"];
        [alert addButtonWithTitle:@"Cancel"];
        NSModalResponse resp = [alert runModal];
        ok = (resp == NSAlertFirstButtonReturn);
#if !__has_feature(objc_arc)
        [alert release];
#endif
    }
    if (completionHandler) completionHandler(ok);
}

- (void)webView:(WKWebView *)webView
runJavaScriptTextInputPanelWithPrompt:(NSString *)prompt
defaultText:(NSString *)defaultText
initiatedByFrame:(WKFrameInfo *)frame
completionHandler:(void (^)(NSString *result))completionHandler {
    (void)webView; (void)frame;
    NSString *result = nil;
    @autoreleasepool {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setAlertStyle:NSAlertStyleInformational];
        [alert setMessageText:prompt ? prompt : @""];
        [alert addButtonWithTitle:@"OK"];
        [alert addButtonWithTitle:@"Cancel"];
        NSTextField *input = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 260, 24)];
        [input setStringValue:defaultText ? defaultText : @""];
        [alert setAccessoryView:input];
        [[alert window] setInitialFirstResponder:input];
        NSModalResponse resp = [alert runModal];
        if (resp == NSAlertFirstButtonReturn) {
            result = [[input stringValue] copy];
        }
#if !__has_feature(objc_arc)
        [input release];
        [alert release];
#endif
    }
    if (completionHandler) {
        completionHandler(result);
    }
#if !__has_feature(objc_arc)
    if (result) [result release];
#endif
}

- (void)webView:(WKWebView *)webView
runOpenPanelWithParameters:(WKOpenPanelParameters *)parameters
initiatedByFrame:(WKFrameInfo *)frame
completionHandler:(void (^)(NSArray<NSURL *> *URLs))completionHandler {
    (void)webView; (void)frame;
    NSArray<NSURL *> *urls = nil;
    @autoreleasepool {
        NSOpenPanel *panel = [NSOpenPanel openPanel];
        [panel setCanChooseFiles:YES];
        [panel setCanChooseDirectories:[parameters allowsDirectories]];
        [panel setAllowsMultipleSelection:[parameters allowsMultipleSelection]];
        if ([panel runModal] == NSModalResponseOK) {
            urls = [[panel URLs] copy];
        }
    }
    if (completionHandler) completionHandler(urls);
#if !__has_feature(objc_arc)
    if (urls) [urls release];
#endif
}

@end

static const void *kSwvUIDelegateKey = &kSwvUIDelegateKey;

extern "C" int swv_install_ui_delegate(void *wkwebview_ptr, void *win_ptr) {
    if (!wkwebview_ptr) return 0;
    @autoreleasepool {
        id obj = (id)wkwebview_ptr;
        if (![obj isKindOfClass:[WKWebView class]]) return 0;
        WKWebView *wv = (WKWebView *)obj;
        StradaWebViewUIDelegate *del = [[StradaWebViewUIDelegate alloc] init];
        del.hostWindow = (NSWindow *)win_ptr;
        [wv setUIDelegate:del];
        objc_setAssociatedObject(wv, kSwvUIDelegateKey, del, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
#if !__has_feature(objc_arc)
        [del release];
#endif
        return 1;
    }
}

/* ============================================================================
 * NSWindowDelegate wrapper (on_closing veto + forwarding)
 * ============================================================================ */

@interface StradaWindowDelegate : NSObject <NSWindowDelegate>
@property (nonatomic, retain) id<NSWindowDelegate> origDelegate;
@property (nonatomic, assign) swv_close_cb_t closeCallback;
@property (nonatomic, assign) void *userArg;
@end

@implementation StradaWindowDelegate

- (BOOL)windowShouldClose:(NSWindow *)sender {
    if (self.closeCallback) {
        int allow = self.closeCallback(self.userArg);
        if (!allow) return NO;
    }
    if (self.origDelegate && [self.origDelegate respondsToSelector:@selector(windowShouldClose:)]) {
        return [self.origDelegate windowShouldClose:sender];
    }
    return YES;
}

- (void)windowWillClose:(NSNotification *)notification {
    if (self.origDelegate && [self.origDelegate respondsToSelector:@selector(windowWillClose:)]) {
        [self.origDelegate windowWillClose:notification];
    }
}

- (BOOL)respondsToSelector:(SEL)aSelector {
    if ([super respondsToSelector:aSelector]) return YES;
    return self.origDelegate && [self.origDelegate respondsToSelector:aSelector];
}

- (id)forwardingTargetForSelector:(SEL)aSelector {
    if (self.origDelegate && [self.origDelegate respondsToSelector:aSelector]) {
        return self.origDelegate;
    }
    return [super forwardingTargetForSelector:aSelector];
}

#if !__has_feature(objc_arc)
- (void)dealloc {
    [_origDelegate release];
    [super dealloc];
}
#endif

@end

static const void *kSwvWinDelegateKey = &kSwvWinDelegateKey;

extern "C" int swv_window_set_on_closing(void *win_ptr, swv_close_cb_t cb, void *arg) {
    if (!win_ptr) return 0;
    @autoreleasepool {
        NSWindow *nswin = (NSWindow *)win_ptr;
        StradaWindowDelegate *wrap = objc_getAssociatedObject(nswin, kSwvWinDelegateKey);
        if (!wrap) {
            wrap = [[StradaWindowDelegate alloc] init];
            wrap.origDelegate = [nswin delegate];
            [nswin setDelegate:wrap];
            objc_setAssociatedObject(nswin, kSwvWinDelegateKey, wrap, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
#if !__has_feature(objc_arc)
            [wrap release];
#endif
        }
        wrap.closeCallback = cb;
        wrap.userArg = arg;
        return 1;
    }
}

extern "C" void swv_uninstall_hooks(void *wkwebview_ptr, void *win_ptr) {
    @autoreleasepool {
        if (wkwebview_ptr) {
            id obj = (id)wkwebview_ptr;
            if ([obj isKindOfClass:[WKWebView class]]) {
                WKWebView *wv = (WKWebView *)obj;
                [wv setUIDelegate:nil];
                objc_setAssociatedObject(wv, kSwvUIDelegateKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        }
        if (win_ptr) {
            NSWindow *nswin = (NSWindow *)win_ptr;
            StradaWindowDelegate *wrap = objc_getAssociatedObject(nswin, kSwvWinDelegateKey);
            if (wrap) {
                wrap.closeCallback = NULL;
                wrap.userArg = NULL;
                [nswin setDelegate:wrap.origDelegate];
                wrap.origDelegate = nil;
                objc_setAssociatedObject(nswin, kSwvWinDelegateKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        }
    }
}

/* ============================================================================
 * File drag-and-drop overlay / contentView subclass
 * ============================================================================ */

static const void *kSwvDropCbKey = &kSwvDropCbKey;
static const void *kSwvDropArgKey = &kSwvDropArgKey;

static NSDragOperation swv_drag_entered_impl(id self, SEL _cmd, id<NSDraggingInfo> sender) {
    (void)self; (void)_cmd;
    NSPasteboard *pb = [sender draggingPasteboard];
    if ([pb canReadObjectForClasses:@[[NSURL class]]
                            options:@{NSPasteboardURLReadingFileURLsOnlyKey: @YES}]) {
        return NSDragOperationCopy;
    }
    return NSDragOperationNone;
}

static BOOL swv_perform_drag_impl(id self, SEL _cmd, id<NSDraggingInfo> sender) {
    (void)_cmd;
    NSValue *cbVal = objc_getAssociatedObject(self, kSwvDropCbKey);
    NSValue *argVal = objc_getAssociatedObject(self, kSwvDropArgKey);
    if (!cbVal) return NO;
    swv_drop_cb_t cb = (swv_drop_cb_t)[cbVal pointerValue];
    void *arg = argVal ? [argVal pointerValue] : NULL;
    if (!cb) return NO;
    NSPasteboard *pb = [sender draggingPasteboard];
    NSArray<NSURL *> *urls = [pb readObjectsForClasses:@[[NSURL class]]
                                               options:@{NSPasteboardURLReadingFileURLsOnlyKey: @YES}];
    if (!urls || [urls count] == 0) return NO;
    NSMutableString *joined = [NSMutableString string];
    for (NSUInteger i = 0; i < [urls count]; i++) {
        NSString *p = [[urls objectAtIndex:i] path];
        if (!p) continue;
        if ([joined length] > 0) [joined appendString:@"\n"];
        [joined appendString:p];
    }
    if ([joined length] == 0) return NO;
    cb([joined UTF8String], arg);
    return YES;
}

extern "C" int swv_window_set_file_drop(void *win_ptr, swv_drop_cb_t cb, void *arg) {
    if (!win_ptr) return 0;
    @autoreleasepool {
        NSWindow *nswin = (NSWindow *)win_ptr;
        NSView *cv = [nswin contentView];
        if (!cv) return 0;
        if (!cb) {
            objc_setAssociatedObject(cv, kSwvDropCbKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(cv, kSwvDropArgKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [cv unregisterDraggedTypes];
            return 1;
        }
        Class origCls = object_getClass(cv);
        const char *origName = class_getName(origCls);
        if (strncmp(origName, "StradaDropHost_", 15) != 0) {
            char subName[128];
            snprintf(subName, sizeof(subName), "StradaDropHost_%s", origName);
            Class subCls = objc_getClass(subName);
            if (!subCls) {
                subCls = objc_allocateClassPair(origCls, subName, 0);
                if (subCls) {
                    class_addMethod(subCls, @selector(draggingEntered:),
                                    (IMP)swv_drag_entered_impl, "Q@:@");
                    class_addMethod(subCls, @selector(draggingUpdated:),
                                    (IMP)swv_drag_entered_impl, "Q@:@");
                    class_addMethod(subCls, @selector(performDragOperation:),
                                    (IMP)swv_perform_drag_impl, "c@:@");
                    objc_registerClassPair(subCls);
                }
            }
            if (subCls) {
                object_setClass(cv, subCls);
            }
        }
        objc_setAssociatedObject(cv, kSwvDropCbKey, [NSValue valueWithPointer:(void *)cb],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(cv, kSwvDropArgKey, [NSValue valueWithPointer:arg],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [cv registerForDraggedTypes:@[NSPasteboardTypeFileURL]];
        return 1;
    }
}

/* ============================================================================
 * OS Shell Helpers (clipboard, dialogs, tray, notifications, theme, URL/file)
 * ============================================================================ */

extern "C" char *swv_clipboard_get(void) {
    @autoreleasepool {
        NSPasteboard *pb = [NSPasteboard generalPasteboard];
        NSString *s = [pb stringForType:NSPasteboardTypeString];
        if (!s) return strdup("");
        const char *utf8 = [s UTF8String];
        return strdup(utf8 ? utf8 : "");
    }
}

extern "C" int swv_clipboard_set(const char *text) {
    @autoreleasepool {
        NSPasteboard *pb = [NSPasteboard generalPasteboard];
        [pb clearContents];
        NSString *s = text ? [NSString stringWithUTF8String:text] : @"";
        return [pb setString:(s ? s : @"") forType:NSPasteboardTypeString] ? 1 : 0;
    }
}

static NSArray<NSString *> *swv_parse_extensions(const char *filters) {
    if (!filters || !filters[0]) return nil;
    NSMutableArray<NSString *> *exts = [NSMutableArray array];
    NSString *f = [NSString stringWithUTF8String:filters];
    if (!f) return nil;
    NSArray<NSString *> *groups = [f componentsSeparatedByString:@";"];
    for (NSString *g in groups) {
        NSRange colon = [g rangeOfString:@":"];
        NSString *extList = (colon.location != NSNotFound)
            ? [g substringFromIndex:(colon.location + 1)]
            : g;
        NSArray<NSString *> *parts = [extList componentsSeparatedByString:@","];
        for (NSString *p in parts) {
            NSString *clean = [[p stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] lowercaseString];
            if ([clean hasPrefix:@"*."]) clean = [clean substringFromIndex:2];
            else if ([clean hasPrefix:@"."]) clean = [clean substringFromIndex:1];
            if ([clean length] > 0 && ![clean isEqualToString:@"*"]) {
                [exts addObject:clean];
            }
        }
    }
    return ([exts count] > 0) ? exts : nil;
}

static void swv_apply_allowed_types(NSSavePanel *panel, const char *filters) {
    NSArray<NSString *> *exts = swv_parse_extensions(filters);
    if (!exts || [exts count] == 0) return;
    #pragma clang diagnostic push
    #pragma clang diagnostic ignored "-Wdeprecated-declarations"
    [panel setAllowedFileTypes:exts];
    #pragma clang diagnostic pop
}

extern "C" char *swv_open_file_dialog(void *win_ptr, const char *title,
                                      const char *filters, int allow_multiple,
                                      int select_dirs) {
    (void)win_ptr;
    @autoreleasepool {
        NSOpenPanel *panel = [NSOpenPanel openPanel];
        if (title && title[0]) {
            [panel setTitle:[NSString stringWithUTF8String:title]];
        }
        [panel setCanChooseFiles:(select_dirs ? NO : YES)];
        [panel setCanChooseDirectories:(select_dirs ? YES : NO)];
        [panel setAllowsMultipleSelection:(allow_multiple ? YES : NO)];
        if (!select_dirs) {
            swv_apply_allowed_types(panel, filters);
        }
        if ([panel runModal] != NSModalResponseOK) {
            return NULL;
        }
        NSArray<NSURL *> *urls = [panel URLs];
        if (!urls || [urls count] == 0) return NULL;
        NSMutableString *out = [NSMutableString string];
        for (NSUInteger i = 0; i < [urls count]; i++) {
            NSString *p = [[urls objectAtIndex:i] path];
            if (!p) continue;
            if ([out length] > 0) [out appendString:@"\n"];
            [out appendString:p];
        }
        const char *utf8 = [out UTF8String];
        return utf8 ? strdup(utf8) : NULL;
    }
}

extern "C" char *swv_save_file_dialog(void *win_ptr, const char *title,
                                      const char *default_name, const char *filters) {
    (void)win_ptr;
    @autoreleasepool {
        NSSavePanel *panel = [NSSavePanel savePanel];
        if (title && title[0]) {
            [panel setTitle:[NSString stringWithUTF8String:title]];
        }
        if (default_name && default_name[0]) {
            [panel setNameFieldStringValue:[NSString stringWithUTF8String:default_name]];
        }
        swv_apply_allowed_types(panel, filters);
        if ([panel runModal] != NSModalResponseOK) {
            return NULL;
        }
        NSURL *url = [panel URL];
        if (!url) return NULL;
        NSString *p = [url path];
        const char *utf8 = p ? [p UTF8String] : NULL;
        return utf8 ? strdup(utf8) : NULL;
    }
}

@interface StradaTrayTarget : NSObject
@property (nonatomic, assign) int trayId;
@property (nonatomic, assign) swv_tray_cb_t callback;
@property (nonatomic, assign) void *userArg;
@property (nonatomic, retain) NSStatusItem *item;
- (void)handleTrayClick:(id)sender;
@end

@implementation StradaTrayTarget
- (void)handleTrayClick:(id)sender {
    (void)sender;
    if (self.callback) {
        self.callback(self.trayId, self.userArg);
    }
}
#if !__has_feature(objc_arc)
- (void)dealloc {
    [_item release];
    [super dealloc];
}
#endif
@end

static NSMutableDictionary<NSNumber *, StradaTrayTarget *> *g_trays = nil;
static int g_next_tray_id = 1;

extern "C" int swv_tray_create(const char *title, const char *tooltip,
                               swv_tray_cb_t cb, void *arg) {
    @autoreleasepool {
        if (!g_trays) {
            g_trays = [[NSMutableDictionary alloc] init];
        }
        NSStatusBar *bar = [NSStatusBar systemStatusBar];
        if (!bar) return 0;
        NSStatusItem *item = [bar statusItemWithLength:NSVariableStatusItemLength];
        if (!item) return 0;
        int tid = g_next_tray_id++;
        StradaTrayTarget *tgt = [[StradaTrayTarget alloc] init];
        tgt.trayId = tid;
        tgt.callback = cb;
        tgt.userArg = arg;
        tgt.item = item;
        NSStatusBarButton *btn = [item button];
        if (btn) {
            [btn setTitle:(title && title[0]) ? [NSString stringWithUTF8String:title] : @""];
            if (tooltip && tooltip[0]) {
                [btn setToolTip:[NSString stringWithUTF8String:tooltip]];
            }
            [btn setTarget:tgt];
            [btn setAction:@selector(handleTrayClick:)];
        }
        [g_trays setObject:tgt forKey:@(tid)];
#if !__has_feature(objc_arc)
        [tgt release];
#endif
        return tid;
    }
}

extern "C" int swv_tray_set_title(int tray_id, const char *title) {
    if (!g_trays || tray_id <= 0) return 0;
    @autoreleasepool {
        StradaTrayTarget *tgt = [g_trays objectForKey:@(tray_id)];
        if (!tgt || !tgt.item) return 0;
        NSStatusBarButton *btn = [tgt.item button];
        if (btn) {
            [btn setTitle:title ? [NSString stringWithUTF8String:title] : @""];
        }
        return 1;
    }
}

extern "C" int swv_tray_destroy(int tray_id) {
    if (!g_trays || tray_id <= 0) return 0;
    @autoreleasepool {
        StradaTrayTarget *tgt = [g_trays objectForKey:@(tray_id)];
        if (!tgt) return 0;
        if (tgt.item) {
            [[NSStatusBar systemStatusBar] removeStatusItem:tgt.item];
        }
        [g_trays removeObjectForKey:@(tray_id)];
        return 1;
    }
}

extern "C" int swv_notify(const char *title, const char *body) {
    NSString *t = title ? [NSString stringWithUTF8String:title] : @"";
    NSString *b = body ? [NSString stringWithUTF8String:body] : @"";
    NSString *escT = [[t stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"]
                         stringByReplacingOccurrencesOfString:@"\"" withString:@"\\\""];
    NSString *escB = [[b stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"]
                         stringByReplacingOccurrencesOfString:@"\"" withString:@"\\\""];
    NSString *script = [NSString stringWithFormat:@"display notification \"%@\" with title \"%@\"",
                        escB, escT];
    const char *s = [script UTF8String];
    if (!s) return 0;
    pid_t pid = fork();
    if (pid == 0) {
        char *args[] = { (char *)"osascript", (char *)"-e", (char *)s, NULL };
        execvp("osascript", args);
        _exit(127);
    }
    if (pid > 0) {
        int st = 0;
        waitpid(pid, &st, WNOHANG);
        return 1;
    }
    return 0;
}

extern "C" int swv_is_dark_mode(void) {
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        if (app && [app respondsToSelector:@selector(effectiveAppearance)]) {
            NSAppearance *ap = [app effectiveAppearance];
            if (ap) {
                NSAppearanceName match = [ap bestMatchFromAppearancesWithNames:@[
                    NSAppearanceNameAqua, NSAppearanceNameDarkAqua
                ]];
                if (match && [match isEqualToString:NSAppearanceNameDarkAqua]) {
                    return 1;
                }
                if (match && [match isEqualToString:NSAppearanceNameAqua]) {
                    return 0;
                }
            }
        }
        NSString *style = [[NSUserDefaults standardUserDefaults] stringForKey:@"AppleInterfaceStyle"];
        return (style && [style isEqualToString:@"Dark"]) ? 1 : 0;
    }
}

static swv_theme_cb_t g_theme_cb = NULL;
static void *g_theme_arg = NULL;
static id g_theme_observer = nil;

extern "C" void swv_on_theme_changed(swv_theme_cb_t cb, void *arg) {
    @autoreleasepool {
        NSDistributedNotificationCenter *dnc = [NSDistributedNotificationCenter defaultCenter];
        if (g_theme_observer) {
            [dnc removeObserver:g_theme_observer];
            g_theme_observer = nil;
        }
        g_theme_cb = cb;
        g_theme_arg = arg;
        if (!cb) return;
        g_theme_observer = [dnc addObserverForName:@"AppleInterfaceThemeChangedNotification"
                                            object:nil
                                             queue:[NSOperationQueue mainQueue]
                                        usingBlock:^(NSNotification *note) {
            (void)note;
            if (g_theme_cb) {
                g_theme_cb(swv_is_dark_mode(), g_theme_arg);
            }
        }];
    }
}

extern "C" int swv_open_url(const char *url) {
    if (!url || !url[0]) return 0;
    @autoreleasepool {
        NSString *s = [NSString stringWithUTF8String:url];
        NSURL *u = s ? [NSURL URLWithString:s] : nil;
        if (!u) return 0;
        return [[NSWorkspace sharedWorkspace] openURL:u] ? 1 : 0;
    }
}

extern "C" int swv_reveal_file(const char *path) {
    if (!path || !path[0]) return 0;
    @autoreleasepool {
        NSString *s = [NSString stringWithUTF8String:path];
        NSURL *u = s ? [NSURL fileURLWithPath:s] : nil;
        if (!u) return 0;
        [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:@[u]];
        return 1;
    }
}

/* ============================================================================
 * Window Geometry & State
 * ============================================================================ */

extern "C" int swv_window_is_fullscreen(void *win_ptr) {
    if (!win_ptr) return 0;
    @autoreleasepool {
        NSWindow *nswin = (NSWindow *)win_ptr;
        return ([nswin styleMask] & NSWindowStyleMaskFullScreen) ? 1 : 0;
    }
}

extern "C" void swv_window_set_fullscreen(void *win_ptr, int fs) {
    if (!win_ptr) return;
    @autoreleasepool {
        NSWindow *nswin = (NSWindow *)win_ptr;
        int want = fs ? 1 : 0;
        int cur = ([nswin styleMask] & NSWindowStyleMaskFullScreen) ? 1 : 0;
        if (cur != want) {
            [nswin toggleFullScreen:nil];
        }
    }
}

extern "C" void swv_window_set_position(void *win_ptr, int x, int y) {
    if (!win_ptr) return;
    @autoreleasepool {
        NSWindow *nswin = (NSWindow *)win_ptr;
        NSScreen *scr = [nswin screen] ? [nswin screen] : [NSScreen mainScreen];
        CGFloat sh = scr ? [scr frame].size.height : 0;
        NSRect f = [nswin frame];
        CGFloat cocoaY = sh - (CGFloat)y - f.size.height;
        [nswin setFrameOrigin:NSMakePoint((CGFloat)x, cocoaY)];
    }
}

extern "C" void swv_window_get_position(void *win_ptr, int *x, int *y) {
    if (x) *x = 0;
    if (y) *y = 0;
    if (!win_ptr) return;
    @autoreleasepool {
        NSWindow *nswin = (NSWindow *)win_ptr;
        NSScreen *scr = [nswin screen] ? [nswin screen] : [NSScreen mainScreen];
        CGFloat sh = scr ? [scr frame].size.height : 0;
        NSRect f = [nswin frame];
        if (x) *x = (int)f.origin.x;
        if (y) *y = (int)(sh - f.origin.y - f.size.height);
    }
}

extern "C" void swv_window_get_size(void *win_ptr, int *w, int *h) {
    if (w) *w = 0;
    if (h) *h = 0;
    if (!win_ptr) return;
    @autoreleasepool {
        NSWindow *nswin = (NSWindow *)win_ptr;
        NSRect cr = [[nswin contentView] frame];
        if (w) *w = (int)cr.size.width;
        if (h) *h = (int)cr.size.height;
    }
}

extern "C" void swv_window_center(void *win_ptr) {
    if (!win_ptr) return;
    @autoreleasepool {
        [(NSWindow *)win_ptr center];
    }
}

extern "C" void swv_window_minimize(void *win_ptr) {
    if (!win_ptr) return;
    @autoreleasepool {
        [(NSWindow *)win_ptr miniaturize:nil];
    }
}

extern "C" void swv_window_maximize(void *win_ptr) {
    if (!win_ptr) return;
    @autoreleasepool {
        [(NSWindow *)win_ptr zoom:nil];
    }
}
