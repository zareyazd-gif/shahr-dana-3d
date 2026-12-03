#include "persian_visual_line.h"
#include <cassert>
#include <iostream>

int main()
{
    using dana::visual_line;
    const auto hello = visual_line(U"سلام");
    assert(hello.rtl && hello.text == U"\ufeE1\ufefc\ufeb3");
    assert(hello.logical_index.size() == hello.text.size());
    assert(hello.logical_index.front() == 3 && hello.logical_index.back() == 0);
    const auto mixed = visual_line(U"شهر دانا ۱۲۳ (۴۵)");
    assert(mixed.rtl && mixed.text.find(U"(۴۵) ۱۲۳") == 0);
    const auto score = visual_line(U"امتیاز: 12/34");
    assert(score.text.find(U"12/34 :") == 0);
    const auto comma = visual_line(U"فارسی: ۱۲۳٬۴۵۶");
    assert(comma.text.find(U"۱۲۳٬۴۵۶ :") == 0);
    assert(visual_line(U"سلام؟").text.front() == U'؟');
    const auto zwnj = visual_line(U"می‌روم");
    assert(zwnj.text == U"\ufee1\ufeed\ufead\ufbfd\ufee3");
    assert(zwnj.logical_index.size() == 5);
    const auto latin = visual_line(U"Hello 123");
    assert(!latin.rtl && latin.text == U"Hello 123");
    for (std::size_t i = 0; i < latin.text.size(); ++i)
        assert(latin.logical_index[i] == i);
    assert(visual_line(U"").text.empty());
    bool rejected = false;
    try { visual_line(U"سلام\nدانا"); }
    catch (const std::invalid_argument &) { rejected = true; }
    assert(rejected);
    std::cout << "PASS: Persian joins, mixed digits, punctuation, ZWNJ, logical mapping, unchanged Latin\n";
}
