/* strada_mobile.h - C ABI for embedding Strada mobile WebView apps on iOS & Android */
#ifndef STRADA_MOBILE_H
#define STRADA_MOBILE_H

#ifdef __cplusplus
extern "C" {
#endif

/**
 * Initialize the Strada runtime and mobile app state.
 * Safe to call multiple times (subsequent calls are no-ops).
 * Returns 0 on success, non-zero on error.
 */
int strada_mobile_init(void);

/**
 * Return the app's UTF-8 HTML document for the native WebView.
 * Caller must free the returned string with strada_mobile_free().
 */
char *strada_mobile_html(void);

/**
 * Dispatch a JSON-RPC call from WebView JavaScript into Strada.
 *
 * @param method     Registered Strada handler name (e.g. "listNotes", "addNote").
 * @param args_json  JSON array string of arguments (e.g. "[\"Buy milk\",\"Today\"]").
 * @return Newly allocated JSON envelope string:
 *           {"ok":true,"result":...}  or  {"ok":false,"error":"..."}
 *         Caller must free with strada_mobile_free().
 */
char *strada_mobile_rpc(const char *method, const char *args_json);

/**
 * Free a string returned by strada_mobile_html() or strada_mobile_rpc().
 */
void strada_mobile_free(char *ptr);

#ifdef __cplusplus
}
#endif

#endif /* STRADA_MOBILE_H */
