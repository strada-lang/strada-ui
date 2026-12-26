#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "strada_mobile.h"

static int passed = 0;
static int failed = 0;

static void ok(int cond, const char *msg) {
    if (cond) {
        passed++;
        printf("ok %d - %s\n", passed + failed, msg);
    } else {
        failed++;
        printf("not ok %d - %s\n", passed + failed, msg);
    }
}

int main(void) {
    ok(strada_mobile_init() == 0, "strada_mobile_init succeeded");
    ok(strada_mobile_init() == 0, "strada_mobile_init is idempotent");

    char *html = strada_mobile_html();
    ok(html != NULL && strstr(html, "Strada Notes") != NULL && strstr(html, "window.stradaCall") != NULL,
       "strada_mobile_html returned mobile HTML with JS bridge");
    strada_mobile_free(html);

    char *info = strada_mobile_rpc("getInfo", "[]");
    ok(info != NULL && strstr(info, "\"ok\":1") != NULL && strstr(info, "Strada Mobile Notes") != NULL,
       "RPC getInfo returned app metadata");
    strada_mobile_free(info);

    char *list1 = strada_mobile_rpc("listNotes", "[]");
    ok(list1 != NULL && strstr(list1, "Hello from Strada!") != NULL,
       "RPC listNotes returned initial notes");
    strada_mobile_free(list1);

    char *added = strada_mobile_rpc("addNote", "[\"Ship iOS App\",\"Compile with Xcode\"]");
    ok(added != NULL && strstr(added, "\"ok\":1") != NULL && strstr(added, "Ship iOS App") != NULL,
       "RPC addNote added note and returned updated list");
    strada_mobile_free(added);

    char *toggled = strada_mobile_rpc("toggleNote", "[3]");
    ok(toggled != NULL && strstr(toggled, "\"ok\":1") != NULL,
       "RPC toggleNote succeeded");
    strada_mobile_free(toggled);

    char *deleted = strada_mobile_rpc("deleteNote", "[3]");
    ok(deleted != NULL && strstr(deleted, "\"ok\":1") != NULL && strstr(deleted, "Ship iOS App") == NULL,
       "RPC deleteNote removed note #3");
    strada_mobile_free(deleted);

    char *err_empty = strada_mobile_rpc("addNote", "[\"\",\"body\"]");
    ok(err_empty != NULL && strstr(err_empty, "\"ok\":0") != NULL && strstr(err_empty, "Title cannot be empty") != NULL,
       "RPC exception returned structured error envelope");
    strada_mobile_free(err_empty);

    char *err_unknown = strada_mobile_rpc("doesNotExist", "[]");
    ok(err_unknown != NULL && strstr(err_unknown, "\"ok\":0") != NULL && strstr(err_unknown, "Unknown RPC method") != NULL,
       "RPC unknown method returned structured error");
    strada_mobile_free(err_unknown);

    char *caps = strada_mobile_rpc("_device.capabilities", "[]");
    ok(caps != NULL && strstr(caps, "\"ok\":1") != NULL &&
       strstr(caps, "haptic") != NULL && strstr(caps, "secure_set") != NULL &&
       strstr(caps, "biometric_auth") != NULL && strstr(caps, "pick_photo") != NULL,
       "RPC _device.capabilities returned native device bridge list");
    strada_mobile_free(caps);

    char *jsb = strada_mobile_rpc("_device.js_bridge", "[]");
    ok(jsb != NULL && strstr(jsb, "\"ok\":1") != NULL &&
       strstr(jsb, "window.stradaDevice") != NULL && strstr(jsb, "__stradaDeviceResolve") != NULL,
       "RPC _device.js_bridge returned JS bridge helper");
    strada_mobile_free(jsb);

    printf("1..%d\n", passed + failed);
    if (failed > 0) {
        printf("FAILED: %d test(s)\n", failed);
        return 1;
    }
    printf("All %d mobile bridge tests passed!\n", passed);
    return 0;
}
