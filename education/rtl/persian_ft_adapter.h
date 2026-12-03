// Dana experimental adapter: shape a single logical line using the existing FT face.
// No changes to stored strings. Caller handles clipping, layout and fallback.
#pragma once
#include "persian_shape.h"
#include "persian_visual_line.h"
#include <ft2build.h>
#include FT_FREETYPE_H
#include FT_TRUETYPE_TABLES_H
#include <hb-ot.h>
#include <cstdlib>

namespace dana {
inline hb_blob_t *read_sfnt_table(hb_face_t *, hb_tag_t tag, void *data)
{
    auto ft = static_cast<FT_Face>(data);
    FT_ULong length = 0;
    if (FT_Load_Sfnt_Table(ft, tag, 0, nullptr, &length) || !length ||
            length > std::numeric_limits<unsigned>::max())
        return hb_blob_get_empty();
    auto *bytes = static_cast<char *>(std::malloc(length));
    if (!bytes)
        return hb_blob_get_empty();
    if (FT_Load_Sfnt_Table(ft, tag, 0, reinterpret_cast<FT_Byte *>(bytes), &length)) {
        std::free(bytes);
        return hb_blob_get_empty();
    }
    return hb_blob_create(bytes, static_cast<unsigned>(length),
        HB_MEMORY_MODE_READONLY, bytes, std::free);
}
inline bool shape_ft_line(FT_Face ft, unsigned pixels, const std::u32string &line,
        ShapedLine &out, bool force = false)
{
    if (!ft || !pixels || pixels > 4096 || !FT_IS_SFNT(ft))
        return false;
    bool rtl_text = false;
    for (auto c : line) {
        if (c == U'\r' || c == U'\n')
            return false; // paragraph layout belongs to a later adapter
        rtl_text = rtl_text || needs_bidi(c);
    }
    if (!rtl_text && !force)
        return false; // keep the original Latin rendering path exactly
    std::unique_ptr<hb_face_t, decltype(&hb_face_destroy)>
        face(hb_face_create_for_tables(read_sfnt_table, ft, nullptr), hb_face_destroy);
    hb_face_set_index(face.get(), static_cast<unsigned>(ft->face_index & 0xffff));
    hb_face_set_upem(face.get(), ft->units_per_EM);
    std::unique_ptr<hb_font_t, decltype(&hb_font_destroy)>
        font(hb_font_create(face.get()), hb_font_destroy);
    hb_ot_font_set_funcs(font.get());
    hb_font_set_scale(font.get(), pixels * 64, pixels * 64);
    out = shape_line(font.get(), line);
    // Fall back as a whole if any glyph is missing; never silently drop letters.
    for (const auto &g : out.glyphs)
        if (!g.glyph || g.glyph >= static_cast<unsigned long>(ft->num_glyphs))
            return false;
    return true;
}
// Shape explicit logical line breaks; retain blank lines and original offsets.
// Automatic wrapping and paragraph-wide BiDi resolution are separate concerns.
struct PositionedLine {
    ShapedLine shaped;
    std::size_t start;
    std::int64_t advance;
};
inline bool shape_ft_lines(FT_Face ft, unsigned pixels, const std::u32string &text,
        std::vector<PositionedLine> &out)
{
    out.clear();
    bool has_rtl = false;
    for (auto c : text)
        has_rtl = has_rtl || needs_bidi(c);
    if (!has_rtl)
        return false;
    std::vector<PositionedLine> lines;
    std::size_t start = 0;
    for (;;) {
        auto end = text.find_first_of(U"\r\n", start);
        if (end == std::u32string::npos)
            end = text.size();
        PositionedLine line{{}, start, 0};
        if (end != start) {
            if (!shape_ft_line(ft, pixels, text.substr(start, end-start), line.shaped, true))
                return false;
            for (const auto &g : line.shaped.glyphs)
                line.advance += g.x_advance;
        }
        lines.push_back(std::move(line));
        if (end == text.size())
            break;
        start = end + 1;
        if (text[end] == U'\r' && start < text.size() && text[start] == U'\n')
            ++start;
    }
    out = std::move(lines);
    return true;
}
} // namespace dana
