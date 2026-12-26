# strada-ui

Cross-platform desktop, game & mobile UI bindings for the [Strada](https://github.com/strada-lang/strada-lang) programming language, targeting **macOS**, **Linux**, **Windows (MSYS2/MinGW64)**, **iOS**, and **Android**.

## Libraries

| Directory | Toolkit | Native Backends | Best For |
|-----------|---------|-----------------|----------|
| [`libui/`](libui/README.md) | **libui-ng** | Cocoa (macOS), GTK 3 (Linux), Win32 (Windows) | Lightweight native OS utilities, tiny static linkage, simple API |
| [`gtk4/`](gtk4/README.md) | **GTK 4** | Quartz/Cocoa (macOS), Wayland/X11 (Linux), Win32 (Windows) | Full-featured desktop apps, CSS styling, rich layout & widgets |
| [`webview/`](webview/README.md) | **webview** | WKWebView (macOS), WebKitGTK (Linux), WebView2 (Windows) | Modern HTML/CSS/JS UIs with Strada JSON RPC backend, no Electron bloat |
| [`stradagui/`](stradagui/README.md) | **StradaGUI** | Swappable `libui` (default) or `gtk4` backend | Write once with one portable desktop API (including Canvas, RGBA image, OS shell) |
| [`raylib/`](raylib/README.md) | **raylib** | OpenGL / Metal (macOS), X11/Wayland (Linux), Win32 (Windows) | 2D/3D hardware-accelerated games, custom shaders, models, audio & render targets |
| [`mobile/`](mobile/README.md) | **iOS & Android** | SwiftUI/WKWebView (iOS), Kotlin/WebView+JNI (Android) | AOT-compiled native mobile apps sharing Strada logic & WebView UI |

## Modules

| Module | Source | How to get it |
|--------|--------|---------------|
| `StradaGUI` | `lib/StradaGUI.strada` (GTK 4), `stradagui/backends/libui/StradaGUI.strada` (libui) | pacco installs the GTK 4 version; the same program runs with either |
| `StradaGUI::GTK4` | `lib/StradaGUI/GTK4.strada` | pacco, or `-L lib` |
| `StradaGUI::Raylib` | `lib/StradaGUI/Raylib.strada` | pacco, or `-L lib` |
| `StradaGUI::LibUI` | `libui/StradaGUI/LibUI.strada` | from this repository: its Makefile builds libui-ng |
| `StradaGUI::WebView` | `webview/StradaGUI/WebView.strada` | from this repository: its Makefile builds webview |

Before this layout the modules were called `gtk4`, `raylib`, `libui` and
`WebView`. The functions are the same: replace `use gtk4;` with
`use StradaGUI::GTK4;` and `gtk4::` with `StradaGUI::GTK4::`, and so on.
`use StradaGUI;` did not change.

### With pacco

```bash
pacco add strada-ui
strada -L pacco_modules $(pkg-config --cflags gtk4) app.strada -o app $(pkg-config --libs gtk4)
strada -L pacco_modules $(pkg-config --cflags raylib) game.strada -o game $(pkg-config --libs raylib)
```

pacco installs only the Strada modules. GTK 4 and raylib themselves come from
the system (`apt install libgtk-4-dev`, `brew install gtk4 raylib`, ...).

## Key Capabilities Across Toolkits

- **`webview/`**: `WKUIDelegate` JS dialogs (`alert`/`confirm`/`prompt`/`runOpenPanel`), `on_closing` veto delegate, file drag-and-drop, OS shell helpers (clipboard, filtered/multi/folder dialogs, system tray, notifications, dark mode + change callback, `open_url`, `reveal_in_file_manager`), window geometry/state (`set_position`/`get_position`/`get_size`/`center`/`minimize`/`maximize`), and a built-in tokenized in-memory loopback asset server (`register_asset`, `register_asset_file`, `start_asset_server`, `asset_url`, `stop_asset_server`).
- **`libui/`**: OS shell helpers (clipboard, dark mode, notifications, URL/file reveal, filtered/folder dialogs, tray, file drop), `new_scroll_area`, live RGBA image (`new_rgba_image`/`rgba_image_update`/`rgba_image_update_ptr`/`rgba_image_fill`), `table_sort_by_column`/`table_set_column_width`, `multiline_entry_get_selection`/`insert`, `window_show_modal`, and `window_add_shortcut`.
- **`gtk4/`**: OS shell helpers (clipboard, dark mode, notifications, URL/file reveal, filtered/folder dialogs, `GtkDropTarget` file drop), live RGBA image (`gdk_memory_texture_new` + `gtk_picture_set_paintable`), `window_new_child`, `table_sort_by_column`/`table_set_column_width`, `text_view_get_selection`/`insert_at_cursor`, and `window_add_shortcut`.
- **`stradagui/`**: Identical portable APIs on both `libui` and `gtk4` backends — OS shell helpers, `new_scroll`, `new_child_window`, unified 2D Canvas (`new_canvas`, `canvas_clear`, `canvas_fill_rect`, `canvas_stroke_rect`, `canvas_fill_circle`, `canvas_draw_line`, `canvas_draw_text`), live RGBA image, `table_sort`, `table_set_column_width`, `textarea_get_selection`/`insert`, and `window_add_shortcut`.
- **`mobile/`**: Native device bridge (`haptic`, `secure_set`/`get`/`delete`, `share`, `notify`, `clipboard_get`/`set`, `device_info`, `pick_photo`, `biometric_auth`) exposed through `MobileBridge` (`_device.capabilities`, `_device.js_bridge`), iOS `stradaDevice` handler, Android `StradaDevice` `@JavascriptInterface`, plus `ios-sim-bundle`, `ios-sim-run`, and `android-emu-run` Make targets.
- **`raylib/`**: Complete keyboard constants (`0..9`, `A..Z`, `F1..F12`, modifiers, nav keys), `Music` streaming, 3D `Model`, `Shader`, `RenderTexture2D`, custom `Font`, and RGBA memory texture APIs.

## Quick Start

```bash
# Build all desktop, game & mobile targets
make

# Run automated test suites for all targets
make test

# Or build/test individually:
make -C libui all test
make -C gtk4 all test
make -C webview all test
make -C stradagui all test
make -C raylib all test
make -C mobile test ios-sim-bundle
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
- `./webview/examples/arcade` — Browser-based arcade game demo

**StradaGUI:**
- `./stradagui/examples/demo_libui` — Portable app demo compiled against `libui` (or `BACKEND=gtk4`)

**raylib:**
- `./raylib/examples/starfighter` — 2D shooter game with audio & collision detection
- `./raylib/examples/cube3d` — 3D camera & geometry demo

**mobile (iOS & Android):**
- `mobile/strada/app.strada` — Shared mobile Notes app cross-compiled to `StradaApp.xcframework` / `StradaMobileApp.app` (iOS Simulator) and `libstrada_app.so` (Android)

## License

GNU General Public License, version 2. See [LICENSE](LICENSE).
