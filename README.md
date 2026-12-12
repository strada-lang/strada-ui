# strada-ui

Cross-platform desktop UI bindings for the [Strada](https://github.com/strada-lang/strada-lang) programming language, targeting **macOS**, **Linux**, and **Windows (MSYS2/MinGW64)**.

## Libraries

| Directory | Toolkit | Native Backends | Best For |
|-----------|---------|-----------------|----------|
| [`libui/`](libui/README.md) | **libui-ng** | Cocoa (macOS), GTK 3 (Linux), Win32 (Windows) | Lightweight native OS utilities, tiny static linkage, simple API |
| [`gtk4/`](gtk4/README.md) | **GTK 4** | Quartz/Cocoa (macOS), Wayland/X11 (Linux), Win32 (Windows) | Full-featured desktop apps, CSS styling, rich layout & widgets |
| [`webview/`](webview/README.md) | **webview** | WKWebView (macOS), WebKitGTK (Linux), WebView2 (Windows) | Modern HTML/CSS/JS UIs with Strada JSON RPC backend, no Electron bloat |

## Quick Start

```bash
# Build all three libraries and all examples
make

# Run automated test suites for all libraries
make test

# Or build/test individually:
make -C libui all test
make -C gtk4 all test
make -C webview all test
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
