# Echo native engine. Built by the Flutter tool for Windows (windows/CMakeLists.txt)
# and by the Android Gradle Plugin (android/build.gradle). The unit tests build
# standalone: cmake -S src -B build -DECHO_BUILD_TESTS=ON
cmake_minimum_required(VERSION 3.10)

project(echo_native_library VERSION 0.1.0 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

option(ECHO_BUILD_TESTS "Build native unit tests" OFF)

if (MSVC)
  # The signal processing is far too slow unoptimized (10 minutes of audio:
  # ~8 s to decode and ~18 s to analyze), and during development the app runs
  # as a debug build. Optimize this directory's code in every configuration.
  # Its only interface is the C API, so the different iterator-debug level
  # cannot mix with the app's.
  foreach(flags CMAKE_C_FLAGS_DEBUG CMAKE_CXX_FLAGS_DEBUG)
    string(REGEX REPLACE "/RTC[1csu]+" "" ${flags} "${${flags}}")
    string(REPLACE "/Od" "/O2" ${flags} "${${flags}}")
    string(REPLACE "/Ob0" "/Ob2" ${flags} "${${flags}}")
  endforeach()
  add_compile_definitions($<$<CONFIG:Debug>:_ITERATOR_DEBUG_LEVEL=0>)
endif()

add_library(echo_analysis STATIC pitch.cpp prosody.cpp quality.cpp endpoint.cpp loopback.cpp player.cpp)
set_target_properties(echo_analysis PROPERTIES POSITION_INDEPENDENT_CODE ON)
target_include_directories(echo_analysis PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})
target_include_directories(echo_analysis PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/third_party)

add_library(echo_native SHARED engine.cpp)
target_link_libraries(echo_native PRIVATE echo_analysis)
set_target_properties(echo_native PROPERTIES
  PUBLIC_HEADER echo_native.h
  OUTPUT_NAME "echo_native"
)
target_compile_definitions(echo_native PUBLIC DART_SHARED_LIB)

if (MSVC)
  target_compile_options(echo_analysis PRIVATE /W4 /utf-8 /bigobj)
  target_compile_options(echo_native PRIVATE /utf-8)
endif()

if (ANDROID)
  # miniaudio loads AAudio / OpenSL ES at runtime.
  target_link_libraries(echo_native PRIVATE dl m log)
  # Support Android 15 16k page size devices.
  target_link_options(echo_native PRIVATE "-Wl,-z,max-page-size=16384")
elseif (UNIX)
  find_package(Threads REQUIRED)
  target_link_libraries(echo_native PRIVATE Threads::Threads dl m)
endif()

if (ECHO_BUILD_TESTS)
  enable_testing()
  add_executable(echo_pitch_tests tests/pitch_tests.cpp)
  target_link_libraries(echo_pitch_tests PRIVATE echo_analysis)
  add_test(NAME echo_pitch_tests COMMAND echo_pitch_tests)
  add_executable(echo_dsp_tests tests/dsp_tests.cpp)
  target_link_libraries(echo_dsp_tests PRIVATE echo_analysis)
  add_test(NAME echo_dsp_tests COMMAND echo_dsp_tests)
  # Needs real audio devices and a WAV argument; run by hand, not in CI.
  add_executable(echo_engine_smoke tests/engine_smoke.cpp)
  target_link_libraries(echo_engine_smoke PRIVATE echo_native)
  target_include_directories(echo_engine_smoke PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
  add_executable(echo_pitch_dump tests/pitch_dump.cpp)
  target_link_libraries(echo_pitch_dump PRIVATE echo_native)
  target_include_directories(echo_pitch_dump PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
endif()
