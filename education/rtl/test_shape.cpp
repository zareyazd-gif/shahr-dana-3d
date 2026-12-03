#include "persian_shape.h"
#include <hb-ot.h>
#include <algorithm>
#include <cassert>
#include <iostream>

int main(int argc, char **argv)
{
    assert(argc == 2);
    auto *blob = hb_blob_create_from_file(argv[1]);
    assert(hb_blob_get_length(blob) > 0);
    auto *face = hb_face_create(blob, 0);
    auto *font = hb_font_create(face);
    hb_ot_font_set_funcs(font);
    auto upem = hb_face_get_upem(face);
    hb_font_set_scale(font, upem, upem);
    using dana::shape_line;
    auto hello = shape_line(font, U"سلام");
    assert(hello.rtl && hello.glyphs.size() == 3);
    assert(hello.glyphs.front().cluster == 3 && hello.glyphs.back().cluster == 0);
    for (const auto &g : hello.glyphs)
        assert(g.glyph != 0 && g.x_advance > 0);
    auto marks = shape_line(font, U"سَلَام");
    assert(marks.rtl && marks.glyphs.size() >= 4);
    assert(std::any_of(marks.glyphs.begin(), marks.glyphs.end(), [](const auto &g) {
        return g.x_advance == 0 && (g.x_offset != 0 || g.y_offset != 0);
    }));
    auto mixed = shape_line(font, U"امتیاز: ۱۲۳ (45)");
    assert(mixed.rtl);
    auto clusterpos = [&](unsigned index) {
        auto it = std::find_if(mixed.glyphs.begin(), mixed.glyphs.end(),
            [&](const auto &g) { return g.cluster == index; });
        assert(it != mixed.glyphs.end());
        return it - mixed.glyphs.begin();
    };
    assert(clusterpos(8) < clusterpos(9) && clusterpos(9) < clusterpos(10));
    assert(clusterpos(13) < clusterpos(14));
    auto latin = shape_line(font, U"ABC 123");
    assert(!latin.rtl && latin.glyphs.size() == 7);
    for (unsigned i = 0; i < latin.glyphs.size(); ++i)
        assert(latin.glyphs[i].cluster == i);
    auto join = shape_line(font, U"بب");
    auto split = shape_line(font, U"ب‌ب");
    assert(join.glyphs.size() == 2 && split.glyphs.size() == 2);
    assert(join.glyphs[0].glyph != split.glyphs[0].glyph);
    // HarfBuzz merges the removed ZWNJ into the following visual cluster.
    // The cluster is a logical span start, not necessarily a visible letter.
    assert(split.glyphs[0].cluster == 1 && split.glyphs[1].cluster == 0);
    assert(split.glyphs[0].glyph == split.glyphs[1].glyph);
    assert(join.glyphs[0].glyph != join.glyphs[1].glyph);
    // Repeated shaping must preserve the same glyph/cluster order.
    auto again = shape_line(font, U"ب‌ب");
    assert(again.glyphs.size() == split.glyphs.size());
    for (unsigned i = 0; i < again.glyphs.size(); ++i) {
        assert(again.glyphs[i].glyph == split.glyphs[i].glyph);
        assert(again.glyphs[i].cluster == split.glyphs[i].cluster);
        assert(again.glyphs[i].x_advance == split.glyphs[i].x_advance);
    }
    assert(shape_line(font, U"").glyphs.empty());
    hb_font_destroy(font);
    hb_face_destroy(face);
    hb_blob_destroy(blob);
    std::cout << "PASS: real glyph shaping, marks, mixed digits, logical clusters, ZWNJ and Latin\n";
}
