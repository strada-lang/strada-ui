/* strada_jni.c - JNI bridge between Android Kotlin/WebView and compiled Strada */
#include <jni.h>
#include <stdlib.h>
#include "strada_mobile.h"

JNIEXPORT jint JNICALL
Java_org_strada_mobile_StradaBridge_nativeInit(JNIEnv *env, jobject thiz) {
    (void)env;
    (void)thiz;
    return (jint)strada_mobile_init();
}

JNIEXPORT jstring JNICALL
Java_org_strada_mobile_StradaBridge_nativeHtml(JNIEnv *env, jobject thiz) {
    (void)thiz;
    char *html = strada_mobile_html();
    jstring result = (*env)->NewStringUTF(env, html ? html : "");
    strada_mobile_free(html);
    return result;
}

JNIEXPORT jstring JNICALL
Java_org_strada_mobile_StradaBridge_nativeRpc(JNIEnv *env, jobject thiz,
                                              jstring jmethod, jstring jargs) {
    (void)thiz;
    const char *method = jmethod ? (*env)->GetStringUTFChars(env, jmethod, NULL) : "";
    const char *args   = jargs   ? (*env)->GetStringUTFChars(env, jargs, NULL)   : "[]";

    char *resp = strada_mobile_rpc(method, args);

    if (jmethod) (*env)->ReleaseStringUTFChars(env, jmethod, method);
    if (jargs)   (*env)->ReleaseStringUTFChars(env, jargs, args);

    jstring result = (*env)->NewStringUTF(env, resp ? resp : "{\"ok\":0,\"error\":\"null response\"}");
    strada_mobile_free(resp);
    return result;
}
