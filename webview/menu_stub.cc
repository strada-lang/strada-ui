// Non-macOS stubs for WebView native menu bar helpers

extern "C" void swv_app_activate(void) {}
extern "C" void swv_menu_begin(const char *app_name, void (*cb)(const char *, void *), void *arg) {
    (void)app_name; (void)cb; (void)arg;
}
extern "C" void swv_menu_add_menu(const char *title) { (void)title; }
extern "C" void swv_menu_add_separator(void) {}
extern "C" void swv_menu_add_item(const char *title, const char *action_id,
                                  const char *key_equiv, unsigned int mods) {
    (void)title; (void)action_id; (void)key_equiv; (void)mods;
}
extern "C" void swv_menu_commit(void) {}
extern "C" int swv_app_set_icon(const char *path) { (void)path; return 0; }
extern "C" int swv_window_is_fullscreen(void *win_ptr) { (void)win_ptr; return 0; }
extern "C" void swv_window_set_fullscreen(void *win_ptr, int fs) { (void)win_ptr; (void)fs; }
