# Dana Android-only OpenType and bidi dependency targets.
if(NOT ANDROID)
    message(FATAL_ERROR "Dana Android RTL adapter requires the Android toolchain")
endif()
if(NOT DEFINED DANA_RTL_ROOT)
    set(DANA_RTL_ROOT "${CMAKE_SOURCE_DIR}/android/native/deps/${ANDROID_ABI}/DanaRTL")
endif()
foreach(path IN ITEMS lib/libfribidi.so lib/libharfbuzz.a include/fribidi/fribidi.h include/harfbuzz/hb.h)
    if(NOT EXISTS "${DANA_RTL_ROOT}/${path}")
        message(FATAL_ERROR "Missing Dana RTL dependency for ${ANDROID_ABI}: ${path}")
    endif()
endforeach()
add_library(dana_fribidi SHARED IMPORTED)
set_target_properties(dana_fribidi PROPERTIES
    IMPORTED_LOCATION "${DANA_RTL_ROOT}/lib/libfribidi.so"
    INTERFACE_INCLUDE_DIRECTORIES "${DANA_RTL_ROOT}/include/fribidi")
add_library(dana_harfbuzz STATIC IMPORTED)
set_target_properties(dana_harfbuzz PROPERTIES
    IMPORTED_LOCATION "${DANA_RTL_ROOT}/lib/libharfbuzz.a"
    INTERFACE_INCLUDE_DIRECTORIES "${DANA_RTL_ROOT}/include/harfbuzz")
add_library(dana_rtl INTERFACE)
target_link_libraries(dana_rtl INTERFACE dana_harfbuzz dana_fribidi)
