// Shape logical text into positioned glyphs in visual order, without changing stored text.
// This is an isolated renderer core, not yet connected to Luanti font drawing.
#pragma once
#include <fribidi.h>
#include <hb.h>
#include <cstdint>
#include <limits>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>

namespace dana {
struct PositionedGlyph {
    hb_codepoint_t glyph;
    unsigned cluster; // UTF-32 cluster start; may include an invisible control or combining mark
    hb_position_t x_advance, y_advance, x_offset, y_offset;
};
struct ShapedLine {
    bool rtl = false;
    std::vector<PositionedGlyph> glyphs;
};
inline bool neutral_script(hb_script_t s)
{
    return s == HB_SCRIPT_COMMON || s == HB_SCRIPT_INHERITED ||
           s == HB_SCRIPT_UNKNOWN || s == HB_SCRIPT_INVALID;
}
inline ShapedLine shape_line(hb_font_t *font, const std::u32string &line)
{
    if (!font)
        throw std::invalid_argument("font required");
    ShapedLine result;
    if (line.empty())
        return result;
    if (line.size() > static_cast<std::size_t>(std::numeric_limits<FriBidiStrIndex>::max()))
        throw std::length_error("line exceeds index range");
    for (auto c : line)
        if (c == U'\r' || c == U'\n')
            throw std::invalid_argument("shape_line expects a single line");
    const auto n = static_cast<FriBidiStrIndex>(line.size());
    std::vector<FriBidiChar> logical(line.begin(), line.end());
    std::vector<FriBidiLevel> levels(n);
    std::vector<FriBidiStrIndex> order(n);
    FriBidiParType base = FRIBIDI_PAR_ON;
    // Request only ordering and levels: never feed presentation forms to HarfBuzz.
    if (!fribidi_log2vis(logical.data(), n, &base, nullptr, nullptr,
                         order.data(), levels.data()))
        throw std::runtime_error("BiDi analysis failed");
    result.rtl = base == FRIBIDI_PAR_RTL;
    std::vector<uint32_t> input(line.begin(), line.end());
    struct Run { unsigned begin, end; FriBidiLevel level; hb_script_t script; };
    std::vector<Run> runs;
    std::vector<unsigned> owner(n);
    auto *unicode = hb_unicode_funcs_get_default();
    for (unsigned begin = 0; begin < input.size();) {
        unsigned end = begin + 1;
        auto script = hb_unicode_script(unicode, input[begin]);
        while (end < input.size() && levels[end] == levels[begin]) {
            auto next = hb_unicode_script(unicode, input[end]);
            if (!neutral_script(next) && !neutral_script(script) && next != script)
                break;
            if (neutral_script(script) && !neutral_script(next))
                script = next;
            ++end;
        }
        for (unsigned i = begin; i < end; ++i)
            owner[i] = static_cast<unsigned>(runs.size());
        runs.push_back({begin, end, levels[begin], script});
        begin = end;
    }
    std::vector<bool> emitted(runs.size(), false);
    for (auto logical_index : order) {
        if (logical_index < 0 || logical_index >= n)
            throw std::runtime_error("invalid visual ordering");
        const auto id = owner[logical_index];
        if (emitted[id])
            continue;
        emitted[id] = true;
        const auto &run = runs[id];
        std::unique_ptr<hb_buffer_t, decltype(&hb_buffer_destroy)>
            buffer(hb_buffer_create(), hb_buffer_destroy);
        if (!hb_buffer_allocation_successful(buffer.get()))
            throw std::bad_alloc();
        hb_buffer_set_direction(buffer.get(), run.level % 2 ? HB_DIRECTION_RTL : HB_DIRECTION_LTR);
        hb_buffer_set_script(buffer.get(), run.script);
        hb_buffer_set_language(buffer.get(), hb_language_from_string(
            run.script == HB_SCRIPT_ARABIC ? "fa" : "und", -1));
        hb_buffer_set_cluster_level(buffer.get(), HB_BUFFER_CLUSTER_LEVEL_MONOTONE_GRAPHEMES);
        hb_buffer_set_flags(buffer.get(), HB_BUFFER_FLAG_REMOVE_DEFAULT_IGNORABLES);
        hb_buffer_add_utf32(buffer.get(), input.data(), static_cast<int>(input.size()),
                            run.begin, static_cast<int>(run.end - run.begin));
        hb_shape(font, buffer.get(), nullptr, 0);
        unsigned count = 0;
        const auto *info = hb_buffer_get_glyph_infos(buffer.get(), &count);
        const auto *pos = hb_buffer_get_glyph_positions(buffer.get(), nullptr);
        for (unsigned i = 0; i < count; ++i) {
            if (info[i].cluster < run.begin || info[i].cluster >= run.end)
                throw std::runtime_error("glyph cluster outside logical run");
            result.glyphs.push_back({info[i].codepoint, info[i].cluster,
                pos[i].x_advance, pos[i].y_advance, pos[i].x_offset, pos[i].y_offset});
        }
    }
    return result;
}
} // namespace dana
