// Offline, display-only Persian line preparation prototype.
// Keep logical text unchanged for translation, storage and editing.
// FriBidi supplies Unicode BiDi and contextual Arabic presentation forms.
// Full HarfBuzz glyph positioning and paragraph wrapping are separate gates.
#pragma once
#include <fribidi.h>
#include <cstddef>
#include <limits>
#include <stdexcept>
#include <string>
#include <vector>

namespace dana {
struct VisualLine {
    std::u32string text;
    std::vector<std::size_t> logical_index;
    bool rtl = false;
};
inline bool needs_bidi(char32_t c)
{
    return (c >= 0x0600 && c <= 0x08ff) ||
        (c >= 0xfb50 && c <= 0xfdff) ||
        (c >= 0xfe70 && c <= 0xfefc) ||
        (c >= 0x200e && c <= 0x200f) ||
        (c >= 0x202a && c <= 0x202e) ||
        (c >= 0x2066 && c <= 0x2069);
}
inline bool invisible_control(char32_t c)
{
    return c == 0xfeff || c == 0x061c ||
        (c >= 0x200b && c <= 0x200f) ||
        (c >= 0x202a && c <= 0x202e) ||
        (c >= 0x2066 && c <= 0x2069);
}
inline VisualLine visual_line(const std::u32string &line)
{
    VisualLine out;
    bool process = false;
    for (auto c : line) {
        if (c == U'\n' || c == U'\r')
            throw std::invalid_argument("visual_line expects one already-wrapped line");
        process = process || needs_bidi(c);
    }
    if (!process) {
        out.text = line;
        for (std::size_t i = 0; i < line.size(); ++i)
            out.logical_index.push_back(i);
        return out;
    }
    if (line.size() > static_cast<std::size_t>(std::numeric_limits<FriBidiStrIndex>::max()))
        throw std::length_error("line exceeds FriBidi index range");
    std::vector<FriBidiChar> logical(line.begin(), line.end()), visual(line.size());
    std::vector<FriBidiStrIndex> map(line.size());
    FriBidiParType base = FRIBIDI_PAR_ON;
    if (!fribidi_log2vis(logical.data(), static_cast<FriBidiStrIndex>(line.size()),
            &base, visual.data(), nullptr, map.data(), nullptr))
        throw std::runtime_error("FriBidi failed");
    out.rtl = base == FRIBIDI_PAR_RTL;
    for (std::size_t i = 0; i < visual.size(); ++i) {
        if (invisible_control(visual[i]))
            continue;
        if (map[i] < 0 || static_cast<std::size_t>(map[i]) >= line.size())
            throw std::runtime_error("invalid visual-to-logical mapping");
        out.text.push_back(static_cast<char32_t>(visual[i]));
        out.logical_index.push_back(static_cast<std::size_t>(map[i]));
    }
    return out;
}
} // namespace dana
