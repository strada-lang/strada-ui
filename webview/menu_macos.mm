#import <Cocoa/Cocoa.h>
#include <string.h>
#include <stdlib.h>

typedef void (*swv_menu_cb_t)(const char *action_id, void *arg);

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

        // Standard macOS Application menu (first menu in menubar)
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
