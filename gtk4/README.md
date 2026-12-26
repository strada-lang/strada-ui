# `StradaGUI::GTK4`: GTK 4 for Strada

Cross-platform GTK 4 GUI bindings for Strada:
- **macOS:** Native Quartz/Cocoa backend (`brew install gtk4 pkg-config`)
- **Linux:** Native Wayland / X11 (`libgtk-4-dev` / `gtk4-devel`)
- **Windows (MSYS2/MinGW64):** Native Win32 (`mingw-w64-x86_64-gtk4`)

## Prerequisites

- `strada` compiler in `PATH` (or override `STRADA=/path/to/strada`)
- GTK 4 development headers and `pkg-config`:
  - **macOS:** `brew install gtk4 pkg-config`
  - **Linux (Debian/Ubuntu):** `sudo apt install libgtk-4-dev pkg-config`
  - **Linux (Fedora):** `sudo dnf install gtk4-devel pkgconf-pkg-config`
  - **Windows (MSYS2 MinGW64):** `pacman -S mingw-w64-x86_64-gtk4 mingw-w64-x86_64-pkgconf`

## Building & Testing

```bash
make          # builds lib/StradaGUI/GTK4.o and all examples
make test     # builds and runs automated GTK 4 tests
```

Run an example:
```bash
./examples/hello
./examples/gallery
./examples/todo
```

## Using in Your Own Strada Program

```strada
use lib "/path/to/strada-ui/lib";
use StradaGUI::GTK4;
```

Compile with `pkg-config --cflags --libs gtk4`:
```bash
strada $(pkg-config --cflags gtk4) myapp.strada -o myapp $(pkg-config --libs gtk4)
```

## Callback State & Memory Management

- All signal handlers, timers (`timeout_add`), idle handlers (`idle_add`), and async dialogs retain their Strada closure via `strada_incref` and automatically release it via `GDestroyNotify` (`strada_decref`) when disconnected or when the widget is destroyed.
- Strada captures **scalar** variables by value, while **hashes** and **arrays** are shared. Store mutable UI state in a `hash` (`my hash %state = (...);`) or scalar reference (`my scalar $ref = \$n;`).

## API Overview

- **Application & Loop:** `application_new`, `application_run`, `application_quit`, `application_on_activate`, `application_on_startup`, `application_window_new`, `application_add_action`, `application_set_accels_for_action`, `timeout_add`, `idle_add`, `source_remove`
- **Signals & Objects:** `signal_connect`, `signal_connect_bool`, `signal_disconnect`, `object_ref`, `object_unref`
- **Windows:** `window_new`, `window_set_title`, `window_get_title`, `window_set_default_size`, `window_get_default_size`, `window_set_child`, `window_set_titlebar`, `window_present`, `window_close`, `window_destroy`, `window_on_close_request`, `window_maximize`, `window_fullscreen`, `window_set_modal`, `window_set_transient_for`
- **Widgets & CSS:** `widget_set_visible`, `widget_set_sensitive`, `widget_set_size_request`, `widget_set_margins`, `widget_set_hexpand`, `widget_set_vexpand`, `widget_set_halign`, `widget_set_valign`, `widget_set_tooltip_text`, `widget_add_css_class`, `widget_remove_css_class`, `widget_has_css_class`, `css_load_global`, `css_load_file_global`
- **Containers:** `box_*`, `grid_*`, `header_bar_*`, `frame_*`, `notebook_*`, `stack_*`, `stack_switcher_*`, `paned_*`, `scrolled_window_*`, `list_box_*`, `separator_new`
- **Controls:** `label_*`, `button_*`, `toggle_button_*`, `check_button_*`, `switch_*`, `editable_*`, `entry_*`, `password_entry_*`, `search_entry_*`, `text_view_*`, `spin_button_*`, `scale_*`, `progress_bar_*`, `spinner_*`, `drop_down_*`, `image_new_from_icon_name`, `picture_new_for_filename`
- **Menus:** `menu_new`, `menu_append`, `menu_append_submenu`, `menu_append_section`, `popover_menu_bar_new_from_model`, `menu_button_*`
- **Async Dialogs (GTK >= 4.10):** `alert_dialog_show`, `file_dialog_open`, `file_dialog_save`, `file_dialog_select_folder`
- **Cairo 2D Drawing:** `drawing_area_*`, `cairo_set_source_rgba`, `cairo_paint`, `cairo_set_line_width`, `cairo_rectangle`, `cairo_arc`, `cairo_move_to`, `cairo_line_to`, `cairo_fill`, `cairo_stroke`, `cairo_select_font_face`, `cairo_set_font_size`, `cairo_show_text`
