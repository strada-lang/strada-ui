# Strada `libui` Bindings (`libui-ng`)

Cross-platform native GUI bindings for Strada backed by [libui-ng](https://github.com/libui-ng/libui-ng):
- **macOS:** Native Cocoa / AppKit
- **Linux:** Native GTK 3
- **Windows (MSYS2/MinGW64):** Native Win32

## Prerequisites

- `strada` compiler in `PATH` (or override `STRADA=/path/to/strada`)
- `meson` and `ninja` (to build `libui-ng` statically into `vendor/libui-ng/build`)
- Platform backend dev libraries:
  - **macOS:** Xcode Command Line Tools (`brew install meson ninja`)
  - **Linux (Debian/Ubuntu):** `sudo apt install meson ninja-build libgtk-3-dev pkg-config`
  - **Linux (Fedora):** `sudo dnf install meson ninja-build gtk3-devel pkgconf-pkg-config`
  - **Windows (MSYS2 MinGW64):** `pacman -S mingw-w64-x86_64-meson mingw-w64-x86_64-ninja mingw-w64-x86_64-gcc`

## Building & Testing

```bash
make          # builds vendor/libui-ng, libui.o, and all examples
make test     # builds and runs automated smoke tests
```

Run an example:
```bash
./examples/hello
./examples/gallery
./examples/drawing
```

## Using in Your Own Strada Program

```strada
use lib "/Users/mflickin/build/strada-ui/libui";
use libui;
```

Compile using the flags shown by `make flags`:

```bash
# macOS
strada -I/Users/mflickin/build/strada-ui/libui/vendor/libui-ng \
    myapp.strada -o myapp \
    /Users/mflickin/build/strada-ui/libui/vendor/libui-ng/build/meson-out/libui.a \
    -Wl,-framework,Foundation -Wl,-framework,AppKit -lobjc

# Linux
strada -I/path/to/strada-ui/libui/vendor/libui-ng \
    myapp.strada -o myapp \
    /path/to/strada-ui/libui/vendor/libui-ng/build/meson-out/libui.a \
    $(pkg-config --libs gtk+-3.0) -lm -ldl
```

## Callback State Note

Strada closures capture **scalar** variables by value, while **hashes** and **arrays** are shared. Store mutable UI state in a `hash` (`my hash %state = ("count" => 0);`) or capture a scalar reference (`my scalar $ref = \$count;`) when mutating state inside event callbacks.

## API Overview

- **Lifecycle:** `init`, `init_or_die`, `uninit`, `run`, `main_loop`, `main_steps`, `main_step`, `quit`, `queue_main`, `timer`, `on_should_quit`
- **Controls (`uiControl`):** `control_destroy`, `control_show`, `control_hide`, `control_visible`, `control_enable`, `control_disable`, `control_enabled`, `control_enabled_to_user`, `control_handle`, `control_parent`, `control_set_parent`, `control_toplevel`
- **Window:** `new_window`, `window_title`, `window_set_title`, `window_position`, `window_set_position`, `window_content_size`, `window_set_content_size`, `window_fullscreen`, `window_set_fullscreen`, `window_borderless`, `window_set_borderless`, `window_margined`, `window_set_margined`, `window_resizeable`, `window_set_resizeable`, `window_focused`, `window_set_child`, `window_on_closing`, `window_on_content_size_changed`, `window_on_position_changed`, `window_on_focus_changed`
- **Containers:** `new_horizontal_box`, `new_vertical_box`, `box_*`, `new_group`, `group_*`, `new_tab`, `tab_*`, `new_form`, `form_*`, `new_grid`, `grid_*`
- **Widgets:** `new_button`, `new_label`, `new_checkbox`, `new_entry`, `new_password_entry`, `new_search_entry`, `new_multiline_entry`, `new_non_wrapping_multiline_entry`, `new_spinbox`, `new_slider`, `new_progress_bar`, `new_horizontal_separator`, `new_vertical_separator`, `new_combobox`, `new_editable_combobox`, `new_radio_buttons`, `new_date_time_picker`, `new_date_picker`, `new_time_picker`, `new_color_button`, `new_font_button`
- **Menus:** `new_menu`, `menu_append_item`, `menu_append_check_item`, `menu_append_quit_item`, `menu_append_preferences_item`, `menu_append_about_item`, `menu_append_separator`, `menu_item_*`
- **Dialogs:** `open_file`, `open_folder`, `save_file`, `msg_box`, `msg_box_error`
- **2D Canvas (`uiArea`):** `new_area`, `new_scrolling_area`, `area_set_size`, `area_queue_redraw_all`, `area_scroll_to`, `draw_new_path`, `draw_free_path`, `draw_path_*`, `draw_fill_solid`, `draw_stroke_solid`, `draw_fill_rect`, `draw_stroke_rect`, `draw_fill_circle`, `draw_text`, `draw_save`, `draw_restore`, `draw_clip`, `draw_translate`, `draw_rotate`, `draw_scale`
