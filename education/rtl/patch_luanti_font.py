"""Experimental explicit-line Luanti font adapter; exact source anchors, no APK."""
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
	std::vector<dana::PositionedLine> lines;
	bool shaped_ok = false;
	try {
		shaped_ok = dana::shape_ft_lines(tt_face, size, utext, lines);
	} catch (const std::exception &) {
		// Keep the original font path available on shaping failure.
	}
	if (shaped_ok) {
		s32 y = offset.Y;
		for (const auto &line : lines) {
			std::int64_t pen = 0;
			const s32 width = std::lround(line.advance / 64.0);
			const s32 x = hcenter ? position.UpperLeftCorner.X +
				(position.getWidth() - width) / 2 :
				offset.X; // caller controls alignment, preserving existing labels and HUD
			for (const auto &g : line.shaped.glyphs) {
				if (loadDanaGlyph(g.glyph)) {
					const auto &glyph = Glyphs[g.glyph - 1];
					auto *page = Glyph_Pages[glyph.glyph_page];
					const auto color_index = line.start + g.cluster;
					page->render_positions.emplace_back(
						x + std::lround((pen + g.x_offset) / 64.0) + glyph.offset.X,
						y + font_metrics.ascender / 64 - glyph.offset.Y -
							std::lround(g.y_offset / 64.0));
					page->render_source_rects.push_back(glyph.source_rect);
					page->render_colors.push_back(color_index < colors.size() ?
						colors[color_index] : fallback_color);
				}
				pen += g.x_advance;
			}
			y += lineHeight;
		}
	} else {
	// Start parsing characters.
''')
    src = replace_once(src, '\t// Draw now.\n', '\t} // Dana legacy fallback\n\n\t// Draw now.\n')
    src = replace_once(src, 'core::dimension2d<u32> CGUITTFont::getDimension(const std::u32string& utext) const\n{',
        '''core::dimension2d<u32> CGUITTFont::getDimension(const std::u32string& utext) const
{
	// Match explicit-line drawing; automatic paragraph wrapping remains separate.
	try {
		std::vector<dana::PositionedLine> lines;
		if (dana::shape_ft_lines(tt_face, size, utext, lines)) {
			std::int64_t width = 0;
			for (const auto &line : lines)
				width = std::max(width, line.advance);
			return core::dimension2d<u32>(std::max<s32>(0, std::lround(width / 64.0)),
				static_cast<u32>(lines.size()) * getLineHeight());
		}
	} catch (const std::exception &) {
		// Keep the original measurement path available.
	}''')
    # Restrict automatic right alignment and new wrapping to read-only Persian textareas.
    edit = root / "irr/src/CGUIEditBox.cpp"
    e = edit.read_text(encoding="utf-8")
    e = replace_once(e, 'void CGUIEditBox::breakText()\n{',
        '''#include "dana_rtl/persian_readonly_wrap.h"
void CGUIEditBox::breakText()
{''')
    e = replace_once(e, '\tif (VScrollBar)\n\t\telWidth -= VScrollBarWidth;\n\twchar_t c;',
        '''	if (VScrollBar)
		elWidth -= VScrollBarWidth;
	if (!IsWritable && MultiLine && WordWrap &&
			dana::has_persian(std::wstring(Text.c_str()))) {
		const auto lines = dana::wrap_readonly(std::wstring(Text.c_str()), elWidth,
			[&](const std::wstring &s) {
				return static_cast<int>(font->getDimension(s.c_str()).Width);
			});
		for (const auto &row : lines) {
			BrokenText.push_back(core::stringw(row.text.c_str()));
			BrokenTextPositions.push_back(static_cast<s32>(row.start));
		}
		return;
	}
	wchar_t c;''')
    # Include helper outside the gui namespace (standard headers must remain global).
    e = replace_once(e, '#include "dana_rtl/persian_readonly_wrap.h"\nvoid CGUIEditBox::breakText()', 'void CGUIEditBox::breakText()')
    e = '#include "dana_rtl/persian_readonly_wrap.h"\n' + e
    edit.write_text(e, encoding="utf-8")
    form = root / "src/gui/guiFormSpecMenu.cpp"
    f = form.read_text(encoding="utf-8")
    f = '#include "dana_rtl/persian_readonly_wrap.h"\n' + f
    f = replace_once(f, 'e->setTextAlignment(gui::EGUIA_UPPERLEFT, gui::EGUIA_UPPERLEFT);',
        '''e->setTextAlignment(!is_editable && dana::has_persian(std::wstring(spec.fdefault.c_str())) ?
				gui::EGUIA_LOWERRIGHT : gui::EGUIA_UPPERLEFT, gui::EGUIA_UPPERLEFT);''')
    form.write_text(f, encoding="utf-8")
    for folder in (edit.parent, form.parent):
        helper = folder / "dana_rtl"
        helper.mkdir(exist_ok=True)
        (helper / "persian_readonly_wrap.h").write_bytes((Path(__file__).parent / "persian_readonly_wrap.h").read_bytes())
    cpp.write_text(src, encoding="utf-8")
    hdr.write_text(decl, encoding="utf-8")
    dest = cpp.parent / "dana_rtl"
    dest.mkdir(exist_ok=True)
    for name in ("persian_shape.h","persian_visual_line.h","persian_ft_adapter.h"):
        (dest / name).write_bytes((Path(__file__).parent / name).read_bytes())

if __name__ == "__main__":
    apply(Path(sys.argv[1]))
