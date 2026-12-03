"""Apply Android-only dependency wiring to the pinned Luanti client."""
from pathlib import Path
import sys

def apply(root):
    path = root / "src/CMakeLists.txt"
    s = path.read_text(encoding="utf-8")
    old = "if(BUILD_CLIENT)\n\tfind_package(Freetype REQUIRED)\nendif()"
    new = """if(BUILD_CLIENT)
	find_package(Freetype REQUIRED)
	if(NOT ANDROID)
		message(FATAL_ERROR "Use the separate Dana desktop adapter")
	endif()
	include(dana_rtl_android.cmake)
endif()"""
    assert s.count(old) == 1
    s = s.replace(old, new)
    old = "\t\t${FREETYPE_LIBRARY}\n\t\t${PLATFORM_LIBS}"
    new = "\t\t${FREETYPE_LIBRARY}\n\t\tdana_rtl\n\t\t${PLATFORM_LIBS}"
    assert s.count(old) == 1
    path.write_text(s.replace(old, new), encoding="utf-8")
    (path.parent / "dana_rtl_android.cmake").write_bytes(
        Path(__file__).with_name("dana_rtl_android.cmake").read_bytes())

if __name__ == "__main__":
    apply(Path(sys.argv[1]))
