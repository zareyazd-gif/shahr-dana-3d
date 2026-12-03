#include "persian_ft_adapter.h"
#include <cassert>
#include <iostream>

int main(int argc, char **argv)
{
    assert(argc == 2);
    FT_Library lib;
    FT_Face ft;
    assert(!FT_Init_FreeType(&lib));
    assert(!FT_New_Face(lib, argv[1], 0, &ft));
    dana::ShapedLine line;
    assert(dana::shape_ft_line(ft, 20, U"سلام", line));
    assert(line.rtl && line.glyphs.size() == 3);
    int advance = 0;
    for (const auto &g : line.glyphs) {
        assert(!FT_Load_Glyph(ft, g.glyph, FT_LOAD_NO_SCALE));
        advance += g.x_advance;
    }
    assert(advance > 0);
    assert(dana::shape_ft_line(ft, 40, U"سلام", line));
    int larger = 0;
    for (const auto &g : line.glyphs)
        larger += g.x_advance;
    assert(larger >= 2 * advance - 3 && larger <= 2 * advance + 3);
    assert(dana::shape_ft_line(ft, 20, U"سَلَام ۱۲۳", line));
    assert(!dana::shape_ft_line(ft, 20, U"Latin 123", line));
    assert(!dana::shape_ft_line(ft, 20, U"سلام\nدانا", line));
    FT_Done_Face(ft);
    FT_Done_FreeType(lib);
    std::cout << "PASS: real FreeType face, glyph IDs, scale, marks and legacy fallback\n";
}
