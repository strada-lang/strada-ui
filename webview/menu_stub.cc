// Non-macOS implementations & safe stubs for WebView native shell helpers

#include <stdlib.h>
#include <string.h>
#include <stdio.h>

#if defined(__linux__)
#include <unistd.h>
#include <sys/wait.h>
#elif defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#include <commdlg.h>
#endif

static char *swv_stub_dup_empty(void) {
    return strdup("");
}

#if defined(__linux__)
static char *swv_run_cmd_capture(char *const argv[]) {
    int pfd[2];
    if (pipe(pfd) != 0) return NULL;
    pid_t pid = fork();
    if (pid == 0) {
        close(pfd[0]);
        dup2(pfd[1], STDOUT_FILENO);
        close(pfd[1]);
        execvp(argv[0], argv);
        _exit(127);
    }
    close(pfd[1]);
    if (pid < 0) {
        close(pfd[0]);
        return NULL;
    }
    size_t cap = 4096, len = 0;
    char *buf = (char *)malloc(cap);
    if (!buf) {
        close(pfd[0]);
        waitpid(pid, NULL, 0);
        return NULL;
    }
    for (;;) {
        if (len + 1024 > cap) {
            cap *= 2;
            char *nb = (char *)realloc(buf, cap);
            if (!nb) break;
            buf = nb;
        }
        ssize_t n = read(pfd[0], buf + len, cap - len - 1);
        if (n <= 0) break;
        len += (size_t)n;
    }
    close(pfd[0]);
    int st = 0;
    waitpid(pid, &st, 0);
    if (!WIFEXITED(st) || WEXITSTATUS(st) != 0) {
        free(buf);
        return NULL;
    }
    while (len > 0 && (buf[len - 1] == '\n' || buf[len - 1] == '\r')) len--;
    buf[len] = '\0';
    return buf;
}

static int swv_run_cmd_bg(char *const argv[]) {
    pid_t pid = fork();
    if (pid == 0) {
        execvp(argv[0], argv);
        _exit(127);
    }
    if (pid > 0) {
        int st = 0;
        waitpid(pid, &st, WNOHANG);
        return 1;
    }
    return 0;
}
#endif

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

extern "C" int swv_install_ui_delegate(void *wkwebview_ptr, void *win_ptr) {
    (void)wkwebview_ptr; (void)win_ptr; return 0;
}
extern "C" void swv_uninstall_hooks(void *wkwebview_ptr, void *win_ptr) {
    (void)wkwebview_ptr; (void)win_ptr;
}
extern "C" int swv_window_set_on_closing(void *win_ptr, int (*cb)(void *), void *arg) {
    (void)win_ptr; (void)cb; (void)arg; return 0;
}
extern "C" int swv_window_set_file_drop(void *win_ptr, void (*cb)(const char *, void *), void *arg) {
    (void)win_ptr; (void)cb; (void)arg; return 0;
}

extern "C" char *swv_clipboard_get(void) {
#if defined(__linux__)
    char *wl[] = { (char *)"wl-paste", (char *)"-n", NULL };
    char *res = swv_run_cmd_capture(wl);
    if (res) return res;
    char *xc[] = { (char *)"xclip", (char *)"-selection", (char *)"clipboard", (char *)"-o", NULL };
    res = swv_run_cmd_capture(xc);
    if (res) return res;
#elif defined(_WIN32)
    if (OpenClipboard(NULL)) {
        HANDLE h = GetClipboardData(CF_TEXT);
        if (h) {
            const char *p = (const char *)GlobalLock(h);
            char *res = p ? strdup(p) : swv_stub_dup_empty();
            GlobalUnlock(h);
            CloseClipboard();
            return res;
        }
        CloseClipboard();
    }
#endif
    return swv_stub_dup_empty();
}

extern "C" int swv_clipboard_set(const char *text) {
#if defined(__linux__)
    const char *s = text ? text : "";
    int pfd[2];
    if (pipe(pfd) == 0) {
        pid_t pid = fork();
        if (pid == 0) {
            close(pfd[1]);
            dup2(pfd[0], STDIN_FILENO);
            close(pfd[0]);
            char *wl[] = { (char *)"wl-copy", NULL };
            execvp(wl[0], wl);
            char *xc[] = { (char *)"xclip", (char *)"-selection", (char *)"clipboard", NULL };
            execvp(xc[0], xc);
            _exit(127);
        }
        close(pfd[0]);
        size_t n = strlen(s);
        if (n > 0) { (void)write(pfd[1], s, n); }
        close(pfd[1]);
        int st = 0;
        waitpid(pid, &st, 0);
        return (WIFEXITED(st) && WEXITSTATUS(st) == 0) ? 1 : 0;
    }
    return 0;
#elif defined(_WIN32)
    const char *s = text ? text : "";
    size_t len = strlen(s) + 1;
    if (!OpenClipboard(NULL)) return 0;
    EmptyClipboard();
    HGLOBAL hg = GlobalAlloc(GMEM_MOVEABLE, len);
    if (!hg) { CloseClipboard(); return 0; }
    memcpy(GlobalLock(hg), s, len);
    GlobalUnlock(hg);
    SetClipboardData(CF_TEXT, hg);
    CloseClipboard();
    return 1;
#else
    (void)text;
    return 0;
#endif
}

extern "C" char *swv_open_file_dialog(void *win_ptr, const char *title,
                                      const char *filters, int allow_multiple,
                                      int select_dirs) {
    (void)win_ptr; (void)filters;
#if defined(__linux__)
    char *argv[12];
    int i = 0;
    argv[i++] = (char *)"zenity";
    argv[i++] = (char *)"--file-selection";
    if (select_dirs) argv[i++] = (char *)"--directory";
    if (allow_multiple) {
        argv[i++] = (char *)"--multiple";
        argv[i++] = (char *)"--separator=\n";
    }
    if (title && title[0]) {
        argv[i++] = (char *)"--title";
        argv[i++] = (char *)title;
    }
    argv[i] = NULL;
    return swv_run_cmd_capture(argv);
#elif defined(_WIN32)
    (void)allow_multiple; (void)select_dirs;
    char buf[4096] = {0};
    OPENFILENAMEA ofn;
    memset(&ofn, 0, sizeof(ofn));
    ofn.lStructSize = sizeof(ofn);
    ofn.lpstrFile = buf;
    ofn.nMaxFile = sizeof(buf);
    ofn.lpstrTitle = title;
    ofn.Flags = OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST;
    if (GetOpenFileNameA(&ofn)) return strdup(buf);
    return NULL;
#else
    (void)title; (void)allow_multiple; (void)select_dirs;
    return NULL;
#endif
}

extern "C" char *swv_save_file_dialog(void *win_ptr, const char *title,
                                      const char *default_name, const char *filters) {
    (void)win_ptr; (void)filters;
#if defined(__linux__)
    char *argv[12];
    int i = 0;
    argv[i++] = (char *)"zenity";
    argv[i++] = (char *)"--file-selection";
    argv[i++] = (char *)"--save";
    argv[i++] = (char *)"--confirm-overwrite";
    if (title && title[0]) {
        argv[i++] = (char *)"--title";
        argv[i++] = (char *)title;
    }
    if (default_name && default_name[0]) {
        argv[i++] = (char *)"--filename";
        argv[i++] = (char *)default_name;
    }
    argv[i] = NULL;
    return swv_run_cmd_capture(argv);
#elif defined(_WIN32)
    char buf[4096] = {0};
    if (default_name) strncpy(buf, default_name, sizeof(buf) - 1);
    OPENFILENAMEA ofn;
    memset(&ofn, 0, sizeof(ofn));
    ofn.lStructSize = sizeof(ofn);
    ofn.lpstrFile = buf;
    ofn.nMaxFile = sizeof(buf);
    ofn.lpstrTitle = title;
    ofn.Flags = OFN_OVERWRITEPROMPT | OFN_PATHMUSTEXIST;
    if (GetSaveFileNameA(&ofn)) return strdup(buf);
    return NULL;
#else
    (void)title; (void)default_name;
    return NULL;
#endif
}

extern "C" int swv_tray_create(const char *title, const char *tooltip,
                               void (*cb)(int, void *), void *arg) {
    (void)title; (void)tooltip; (void)cb; (void)arg;
    return 0;
}
extern "C" int swv_tray_set_title(int tray_id, const char *title) {
    (void)tray_id; (void)title;
    return 0;
}
extern "C" int swv_tray_destroy(int tray_id) {
    (void)tray_id;
    return 0;
}

extern "C" int swv_notify(const char *title, const char *body) {
#if defined(__linux__)
    char *argv[] = { (char *)"notify-send", (char *)(title ? title : ""), (char *)(body ? body : ""), NULL };
    return swv_run_cmd_bg(argv);
#else
    (void)title; (void)body;
    return 0;
#endif
}

extern "C" int swv_is_dark_mode(void) {
#if defined(__linux__)
    char *argv[] = { (char *)"gsettings", (char *)"get", (char *)"org.gnome.desktop.interface", (char *)"color-scheme", NULL };
    char *res = swv_run_cmd_capture(argv);
    if (res) {
        int dark = (strstr(res, "dark") != NULL) ? 1 : 0;
        free(res);
        return dark;
    }
#elif defined(_WIN32)
    DWORD val = 1, sz = sizeof(val);
    if (RegGetValueA(HKEY_CURRENT_USER,
            "Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize",
            "AppsUseLightTheme", RRF_RT_REG_DWORD, NULL, &val, &sz) == ERROR_SUCCESS) {
        return val == 0 ? 1 : 0;
    }
#endif
    return 0;
}

extern "C" void swv_on_theme_changed(void (*cb)(int, void *), void *arg) {
    (void)cb; (void)arg;
}

extern "C" int swv_open_url(const char *url) {
    if (!url || !url[0]) return 0;
#if defined(__linux__)
    char *argv[] = { (char *)"xdg-open", (char *)url, NULL };
    return swv_run_cmd_bg(argv);
#elif defined(_WIN32)
    return ((INT_PTR)ShellExecuteA(NULL, "open", url, NULL, NULL, SW_SHOWNORMAL) > 32) ? 1 : 0;
#else
    return 0;
#endif
}

extern "C" int swv_reveal_file(const char *path) {
    if (!path || !path[0]) return 0;
#if defined(__linux__)
    char *argv[] = { (char *)"xdg-open", (char *)path, NULL };
    return swv_run_cmd_bg(argv);
#elif defined(_WIN32)
    char arg[4200];
    snprintf(arg, sizeof(arg), "/select,\"%s\"", path);
    return ((INT_PTR)ShellExecuteA(NULL, "open", "explorer.exe", arg, NULL, SW_SHOWNORMAL) > 32) ? 1 : 0;
#else
    return 0;
#endif
}

extern "C" int swv_window_is_fullscreen(void *win_ptr) { (void)win_ptr; return 0; }
extern "C" void swv_window_set_fullscreen(void *win_ptr, int fs) { (void)win_ptr; (void)fs; }
extern "C" void swv_window_set_position(void *win_ptr, int x, int y) { (void)win_ptr; (void)x; (void)y; }
extern "C" void swv_window_get_position(void *win_ptr, int *x, int *y) {
    (void)win_ptr; if (x) *x = 0; if (y) *y = 0;
}
extern "C" void swv_window_get_size(void *win_ptr, int *w, int *h) {
    (void)win_ptr; if (w) *w = 0; if (h) *h = 0;
}
extern "C" void swv_window_center(void *win_ptr) { (void)win_ptr; }
extern "C" void swv_window_minimize(void *win_ptr) { (void)win_ptr; }
extern "C" void swv_window_maximize(void *win_ptr) { (void)win_ptr; }
