# StradaGUI

Optional, backend-agnostic Strada GUI abstraction layer that compiles the **exact same Strada application source** against either `libui` (Cocoa / Win32 / GTK 3) or `gtk4` underneath.

## Quick Example

```strada
use StradaGUI;

func main() int {
    return StradaGUI::run_app("org.example.app", "Hello", 520, 400, func (int $win) void {
        my int $tabs = StradaGUI::new_tabs();
        my int $tbl = StradaGUI::new_table(["Name", "Role"], 0);
        StradaGUI::table_append_row($tbl, ["Alice", "Engineer"]);
        StradaGUI::tabs_append($tabs, "Team", $tbl);
        StradaGUI::window_set_child($win, $tabs);
    });
}
```

## Swapping Toolkits

```sh
make demo               # Compiles against libui (native Cocoa/Win32/GTK3)
make BACKEND=gtk4 demo  # Compiles the exact same source against GTK 4
make test               # Verifies test_stradagui.strada against both backends
```
