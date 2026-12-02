cmake_minimum_required(VERSION 3.22)
project(hearclear_denoise LANGUAGES C)
set(RNNOISE vendor/rnnoise)
add_library(hearclear_denoise SHARED
    denoise_jni.c
    ${RNNOISE}/src/denoise.c
    ${RNNOISE}/src/rnn.c
    ${RNNOISE}/src/rnn_data.c
    ${RNNOISE}/src/rnn_reader.c
    ${RNNOISE}/src/pitch.c
    ${RNNOISE}/src/kiss_fft.c
    ${RNNOISE}/src/celt_lpc.c)
target_include_directories(hearclear_denoise PRIVATE ${RNNOISE}/include)
target_compile_options(hearclear_denoise PRIVATE -O3 -fvisibility=hidden)
target_link_libraries(hearclear_denoise PRIVATE m)
