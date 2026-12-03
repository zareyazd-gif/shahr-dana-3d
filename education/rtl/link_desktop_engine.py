"""Link tested RTL dependencies into a desktop-only integration candidate."""
from pathlib import Path
import sys

def apply(root):
    path = root / "src/CMakeLists.txt"
    s = path.read_text(encoding="utf-8")
    old = "if(BUILD_CLIENT)\n\tfind_package(Freetype REQUIRED)\nendif()"
    new = """if(BUILD_CLIENT)
	find_package(Freetype REQUIRED)
	# Dana desktop integration audit. Android requires a separate dependency path.
	if(ANDROID)
		message(FATAL_ERROR "Dana desktop RTL link adapter must not be used for Android")
	endif()
	find_package(PkgConfig REQUIRED)
	pkg_check_modules(DANA_RTL REQUIRED IMPORTED_TARGET fribidi harfbuzz)
endif()"""
    assert s.count(old) == 1
    s = s.replace(old, new)
    old = "\t\t${FREETYPE_LIBRARY}\n\t\t${PLATFORM_LIBS}"
    new = "\t\t${FREETYPE_LIBRARY}\n\t\tPkgConfig::DANA_RTL\n\t\t${PLATFORM_LIBS}"
    assert s.count(old) == 1
    path.write_text(s.replace(old, new), encoding="utf-8")

if __name__ == "__main__":
    apply(Path(sys.argv[1]))
