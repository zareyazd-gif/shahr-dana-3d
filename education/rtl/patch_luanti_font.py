"""Experimental single-line Luanti font adapter; exact source anchors, no APK."""
import sys
from pathlib import Path

def apply(root):
    cpp = root / "src/irrlicht_changes/CGUITTFont.cpp"
    hdr = root / "src/irrlicht_changes/CGUITTFont.h"
    src = cpp.read_text(encoding="utf-8")
    decl = hdr.read_text(encoding="utf-8")
    def replace_once(s, old, new):
        if s.count(old) != 1:
            raise ValueError("Unexpected Luanti font anchor: " + old[:160])
        return s.replace(old, new, 1)
    decl = replace_once(decl, 'u32 getGlyphIndexByChar(char32_t c) const;',
        'u32 getGlyphIndexByChar(char32_t c) const;\n\t\t\t// Dana: glyph-ID cache access for OpenType-shaped runs.\n\t\t\tbool loadDanaGlyph(u32 glyph_id) const;')
    src = replace_once(src, '#include "CGUITTFont.h"',
        '#include "CGUITTFont.h"\n#include "dana_rtl/persian_ft_adapter.h"\n#include <cmath>')
    src = replace_once(src, 'u32 CGUITTFont::getGlyphIndexByChar(char32_t c) const',
        '''// Dana: shaped glyphs do not always have a standalone Unicode character.
bool CGUITTFont::loadDanaGlyph(u32 glyph_id) const
{
	if (!glyph_id || glyph_id > Glyphs.size())
		return false;
	auto &glyph = Glyphs[glyph_id - 1];
	if (glyph.isLoaded())
		return true;
	glyph.preload(glyph_id, tt_face, const_cast<CGUITTFont *>(this), size, load_flags);
	if (!glyph.isLoaded())
		return false;
	auto *surface = glyph.createGlyphImage(tt_face->glyph->bitmap, Driver);
	Glyph_Pages[glyph.glyph_page]->pushGlyphToBePaged(&glyph, surface);
	return true;
}

u32 CGUITTFont::getGlyphIndexByChar(char32_t c) const''')
    src = replace_once(src, '\t// Start parsing characters.\n',
        '''	// Dana: draw logical Persian as positioned OpenType glyphs.
	dana::ShapedLine shaped;
	bool shaped_ok = false;
	try {
		shaped_ok = dana::shape_ft_line(tt_face, size, utext, shaped);
	} catch (const std::exception &) {
		// Keep the original font path available on shaping failure.
	}
	if (shaped_ok) {
		s32 pen = 0;
		for (const auto &g : shaped.glyphs) {
			if (loadDanaGlyph(g.glyph)) {
				const auto &glyph = Glyphs[g.glyph - 1];
				auto *page = Glyph_Pages[glyph.glyph_page];
				page->render_positions.emplace_back(
					offset.X + std::lround((pen + g.x_offset) / 64.0) + glyph.offset.X,
					offset.Y + font_metrics.ascender / 64 - glyph.offset.Y -
						std::lround(g.y_offset / 64.0));
				page->render_source_rects.push_back(glyph.source_rect);
				page->render_colors.push_back(g.cluster < colors.size() ?
					colors[g.cluster] : fallback_color);
			}
			pen += g.x_advance;
		}
	} else {
	// Start parsing characters.
''')
    src = replace_once(src, '\t// Draw now.\n', '\t} // Dana legacy fallback\n\n\t// Draw now.\n')
    src = replace_once(src, 'core::dimension2d<u32> CGUITTFont::getDimension(const std::u32string& utext) const\n{',
        '''core::dimension2d<u32> CGUITTFont::getDimension(const std::u32string& utext) const
{
	// Match the single-line drawing path. Paragraph wrapping is not changed here.
	try {
		dana::ShapedLine shaped;
		if (dana::shape_ft_line(tt_face, size, utext, shaped)) {
			s32 width = 0;
			for (const auto &g : shaped.glyphs)
				width += g.x_advance;
			return core::dimension2d<u32>(std::max<s32>(0, std::lround(width / 64.0)), getLineHeight());
		}
	} catch (const std::exception &) {
		// Keep the original measurement path available.
	}''')
    cpp.write_text(src, encoding="utf-8")
    hdr.write_text(decl, encoding="utf-8")
    dest = cpp.parent / "dana_rtl"
    dest.mkdir(exist_ok=True)
    for name in ("persian_shape.h","persian_visual_line.h","persian_ft_adapter.h"):
        (dest / name).write_bytes((Path(__file__).parent / name).read_bytes())

if __name__ == "__main__":
    apply(Path(sys.argv[1]))
