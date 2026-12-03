// Read-only text wrapping; never reverse or mutate the logical string.
#pragma once
#include <string>
#include <vector>
#include <cstddef>
namespace dana {
struct WrappedText { std::wstring text; std::size_t start; };
inline bool has_persian(const std::wstring &s)
{
    for (auto c : s)
        if ((c >= 0x0600 && c <= 0x08ff) ||
            (c >= 0xfb50 && c <= 0xfdff) ||
            (c >= 0xfe70 && c <= 0xfefc))
            return true;
    return false;
}
template<class Measure>
std::vector<WrappedText> wrap_readonly(const std::wstring &text, int width, Measure measure)
{
    std::vector<WrappedText> out;
    std::size_t p=0;
    for (;;) {
        auto end=text.find_first_of(L"\r\n",p);
        if (end==std::wstring::npos) end=text.size();
        auto start=p;
        while (start<end) {
            auto stop=start;
            auto last_fit=start;
            do {
                while (stop<end && text[stop]!=L' ' && text[stop]!=L'\t') ++stop;
                if (stop==start) {
                    while (stop<end && (text[stop]==L' ' || text[stop]==L'\t')) ++stop;
                }
                if (last_fit!=start && measure(text.substr(start,stop-start))>width)
                    break;
                last_fit=stop;
                while (stop<end && (text[stop]==L' ' || text[stop]==L'\t')) ++stop;
            } while (stop<end);
            if (stop==end && (last_fit==end || measure(text.substr(start,end-start))<=width))
                last_fit=end;
            if (last_fit==start) last_fit=end; // never discard an oversized word
            out.push_back({text.substr(start,last_fit-start),start});
            start=last_fit;
            while (start<end && (text[start]==L' ' || text[start]==L'\t')) ++start;
        }
        if (p==end) out.push_back({L"",p});
        if (end==text.size()) break;
        p=end+1;
        if (text[end]==L'\r' && p<text.size() && text[p]==L'\n') ++p;
    }
    return out;
}
}
