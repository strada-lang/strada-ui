# Strada `WebView` Bindings (`webview/webview`)

Cross-platform native WebView bindings for Strada backed by [webview/webview](https://github.com/webview/webview), using the OS's built-in browser engine (no Electron/Chromium bundle):
- **macOS:** Native Cocoa + **WKWebView**
- **Linux:** Native GTK + **WebKitGTK** (`webkitgtk-6.0` or `webkit2gtk-4.1` / `4.0`)
- **Windows (MSYS2/MinGW64):** Native Win32 + **WebView2** (Microsoft Edge)

## Prerequisites

- `strada` compiler in `PATH` (or override `STRADA=/path/to/strada`)
- C++14 compiler (`c++` / `g++` / `clang++`) to build the tiny static `libwebview.a` wrapper (~160 KB)
- Platform WebView libraries:
  - **macOS:** Xcode Command Line Tools (WebKit & Cocoa are built into macOS)
  - **Linux (Debian/Ubuntu):** `sudo apt install libgtk-4-dev libwebkitgtk-6.0-dev pkg-config` (or `libgtk-3-dev libwebkit2gtk-4.1-dev`)
  - **Linux (Fedora):** `sudo dnf install gtk4-devel webkitgtk6.0-devel pkgconf-pkg-config`
  - **Windows (MSYS2 MinGW64):** `pacman -S mingw-w64-x86_64-gcc` + WebView2 runtime (preinstalled on Windows 11)

## Building & Testing

```bash
make          # builds build/libwebview.a, WebView.o, and all examples
make test     # builds and runs automated tests
```

Run an example:
```bash
./examples/hello
./examples/notes
```

## Using in Your Own Strada Program

```strada
use lib "/Users/mflickin/build/strada-ui/webview";
use WebView;
```

Compile using the flags printed by `make flags`:

```bash
# macOS
strada -DWEBVIEW_STATIC -I/Users/mflickin/build/strada-ui/webview/vendor/webview/core/include \
    myapp.strada -o myapp \
    /Users/mflickin/build/strada-ui/webview/build/libwebview.a \
    -Wl,-framework,WebKit -Wl,-framework,Cocoa -lc++ -ldl
```

## API Overview

- **Lifecycle:** `create($debug)`, `create_with_window($debug, $native_window)`, `run($w)`, `terminate($w)`, `destroy($w)`, `dispatch($w, $cb)`
- **Native Handles:** `get_window($w)`, `get_native_handle($w, $kind)`
- **Window & Content:** `set_title($w, $title)`, `set_size($w, $width, $height, $hints)`, `navigate($w, $url)`, `set_html($w, $html)`, `init_js($w, $js)`, `eval($w, $js)`
- **JS ↔ Strada RPC:**
  - `bind_sync($w, $name, func (str $req_json) str { ... })` — returns a JSON string (or `undef`) directly to the JS Promise
  - `bind($w, $name, func (str $id, str $req_json) void { ... WebView::return_result($w, $id, 0, $json); })` — async binding for deferred responses or custom error status
  - `unbind($w, $name)`, `return_result($w, $id, $status, $result_json)`
- **Utilities:** `version()`, `version_string()`, `json_quote($str)`
- **Constants:** `HINT_NONE/MIN/MAX/FIXED`, `HANDLE_UI_WINDOW/UI_WIDGET/BROWSER_CONTROLLER`, `ERROR_OK/DUPLICATE/NOT_FOUND/...`
