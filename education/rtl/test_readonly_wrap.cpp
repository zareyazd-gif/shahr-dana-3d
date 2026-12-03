#include "persian_readonly_wrap.h"
#include <cassert>
#include <iostream>
int main()
{
    auto m=[](const std::wstring &s){return static_cast<int>(s.size());};
    assert(dana::has_persian(L"شهر دانا") && !dana::has_persian(L"ABC"));
    const std::wstring text=L"سلام دانا ۱۲۳\r\n\nپایان";
    auto lines=dana::wrap_readonly(text,8,m);
    assert(lines.size()==4);
    assert(lines[0].text==L"سلام" && lines[0].start==0);
    assert(lines[1].text==L"دانا ۱۲۳" && lines[1].start==5);
    assert(lines[2].text.empty());
    assert(lines[3].text==L"پایان");
    assert(dana::wrap_readonly(L"می‌روم",2,m)[0].text==L"می‌روم");
    assert(dana::wrap_readonly(L"سلام\n",20,m).size()==2);
    assert(dana::wrap_readonly(L"",20,m).size()==1);
    auto longword=dana::wrap_readonly(L"سلام‌دانا پایان",4,m);
    assert(longword.size()==2 && longword[0].text==L"سلام‌دانا");
    std::cout<<"PASS: read-only logical wrapping, last letter, ZWNJ, empty lines and CRLF\n";
}
