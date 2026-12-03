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
    std::vector<dana::PositionedLine> lines;
    const std::u32string story=U"سلام\r\n\nدانا ۱۲۳\rABC\n";
    assert(dana::shape_ft_lines(ft,20,story,lines));
    assert(lines.size()==5);
    assert(lines[0].start==0 && lines[0].shaped.rtl);
    assert(lines[1].start==6 && lines[1].shaped.glyphs.empty());
    assert(lines[2].start==7 && lines[2].shaped.rtl);
    assert(lines[3].start==16 && !lines[3].shaped.rtl);
    assert(lines[4].start==story.size() && lines[4].shaped.glyphs.empty());
    assert(lines[0].advance==advance && lines[2].advance>0);
    assert(!dana::shape_ft_lines(ft,20,U"ABC\n123",lines));
    assert(lines.empty());
    FT_Done_Face(ft);
    FT_Done_FreeType(lib);
    std::cout << "PASS: real FreeType face, glyph IDs, scale, marks and legacy fallback\n";
}
