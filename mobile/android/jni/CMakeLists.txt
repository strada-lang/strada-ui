cmake_minimum_required(VERSION 3.22.1)
project(strada_app C)

# Expects build/app.c to be generated beforehand via `stradac`
set(MOBILE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../..")
if(NOT DEFINED STRADA_RT)
    set(STRADA_RT "${MOBILE_DIR}/../../strada-lang/runtime")
endif()

add_library(strada_app SHARED
    "${MOBILE_DIR}/build/app.c"
    "${STRADA_RT}/strada_runtime.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/strada_jni.c"
)

target_include_directories(strada_app PRIVATE
    "${STRADA_RT}"
    "${MOBILE_DIR}/include"
)

target_compile_options(strada_app PRIVATE
    -O2 -std=c99
    -Wno-unused-variable -Wno-unused-function -Wno-return-type -Wno-unused-value
)

find_library(log-lib log)
target_link_libraries(strada_app ${log-lib} m dl)
