# strada-ui

Cross-platform desktop & mobile UI bindings for the [Strada](https://github.com/strada-lang/strada-lang) programming language, targeting **macOS**, **Linux**, **Windows (MSYS2/MinGW64)**, **iOS**, and **Android**.

## Libraries

| Directory | Toolkit | Native Backends | Best For |
|-----------|---------|-----------------|----------|
| [`libui/`](libui/README.md) | **libui-ng** | Cocoa (macOS), GTK 3 (Linux), Win32 (Windows) | Lightweight native OS utilities, tiny static linkage, simple API |
| [`gtk4/`](gtk4/README.md) | **GTK 4** | Quartz/Cocoa (macOS), Wayland/X11 (Linux), Win32 (Windows) | Full-featured desktop apps, CSS styling, rich layout & widgets |
| [`webview/`](webview/README.md) | **webview** | WKWebView (macOS), WebKitGTK (Linux), WebView2 (Windows) | Modern HTML/CSS/JS UIs with Strada JSON RPC backend, no Electron bloat |
| [`mobile/`](mobile/README.md) | **iOS & Android** | SwiftUI/WKWebView (iOS), Kotlin/WebView+JNI (Android) | AOT-compiled native mobile apps sharing Strada logic & WebView UI |

## Quick Start

```bash
# Build all desktop & mobile targets
make

# Run automated test suites for all targets
make test

# Or build/test individually:
make -C libui all test
make -C gtk4 all test
make -C webview all test
make -C mobile host-test ios
```

## Examples

**libui-ng:**
- `./libui/examples/hello` — Starter window, text entry, and click counter
- `./libui/examples/gallery` — Tabs, forms, inputs, sliders, progress bar, pickers, menus, dialogs
- `./libui/examples/drawing` — Interactive 2D vector canvas (`uiArea`)

**GTK 4:**
- `./gtk4/examples/hello` — `GtkApplication` window with CSS styling and counter
- `./gtk4/examples/gallery` — `HeaderBar`, `StackSwitcher`, `Grid`, `DropDown`, `Switch`, `TextView`, `DrawingArea` (Cairo), async dialogs
- `./gtk4/examples/todo` — Task list app with `ListBox`, `CheckButton`, CSS classes, and dynamic row removal

**webview:**
- `./webview/examples/hello` — Styled HTML/CSS/JS card calling Strada via `JSON` RPC
- `./webview/examples/notes` — Interactive Notes app backed by Strada state and `bind_sync`

**mobile (iOS & Android):**
- `mobile/strada/app.strada` — Shared mobile Notes app cross-compiled to `StradaApp.xcframework` (iOS) and `libstrada_app.so` (Android)
