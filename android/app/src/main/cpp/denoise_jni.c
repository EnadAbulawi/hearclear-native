#include <jni.h>
#include <stdint.h>
#include <rnnoise.h>

enum { FRAME_SIZE = 480 };

JNIEXPORT jlong JNICALL
Java_com_example_sound_1assist_audio_NoiseWorker_create(JNIEnv *env, jobject self) {
    if (rnnoise_get_frame_size() != FRAME_SIZE) return 0;
    return (jlong)(intptr_t)rnnoise_create(NULL);
}

JNIEXPORT void JNICALL
Java_com_example_sound_1assist_audio_NoiseWorker_destroy(JNIEnv *env, jobject self, jlong handle) {
    if (handle) rnnoise_destroy((DenoiseState *)(intptr_t)handle);
}

JNIEXPORT jboolean JNICALL
Java_com_example_sound_1assist_audio_NoiseWorker_process(
    JNIEnv *env, jobject self, jlong handle, jshortArray input, jfloatArray output) {
    if (!handle || (*env)->GetArrayLength(env, input) != FRAME_SIZE ||
                   (*env)->GetArrayLength(env, output) != FRAME_SIZE) return JNI_FALSE;
    jshort pcm[FRAME_SIZE];
    float noisy[FRAME_SIZE];
    float clean[FRAME_SIZE];
    (*env)->GetShortArrayRegion(env, input, 0, FRAME_SIZE, pcm);
    if ((*env)->ExceptionCheck(env)) return JNI_FALSE;
    for (int i = 0; i < FRAME_SIZE; i++) noisy[i] = pcm[i];
    rnnoise_process_frame((DenoiseState *)(intptr_t)handle, clean, noisy);
    (*env)->SetFloatArrayRegion(env, output, 0, FRAME_SIZE, clean);
    return (*env)->ExceptionCheck(env) ? JNI_FALSE : JNI_TRUE;
}
