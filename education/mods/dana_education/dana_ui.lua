-- Original geometric robot illustration; no external image, font or audio.
-- Coordinates are in Luanti formspec units, relative to the supplied origin.
local M={}
-- Change displayed numerals only; never modify IDs, stored numbers or input syntax.
local digits={["0"]="۰",["1"]="۱",["2"]="۲",["3"]="۳",["4"]="۴",["5"]="۵",["6"]="۶",["7"]="۷",["8"]="۸",["9"]="۹"}
function M.fa_digits(value)
    return (tostring(value):gsub("%d",digits))
end
-- Local education palette. Suppress the upstream neon theme only in Dana forms.
function M.theme(form)
    local prefix,body=form:match("^(formspec_version%[4%]size%[[^%]]+%])(.*)$")
    assert(prefix,"Unexpected Dana formspec header")
    return prefix.."no_prepend[]bgcolor[#142D42;both;#0D213688]"..
        "style_type[label;textcolor=#F3F8FC;font_size=*1.12]"..
        "style_type[textarea;textcolor=#F3F8FC;border=false;font_size=*1.18]"..
        "style_type[button,button_exit;bgcolor=#315F8A;textcolor=#FFFFFF;font=bold;border=true;font_size=*1.12]"..
        "style_type[button:hovered,button_exit:hovered;bgcolor=#457BA3]"..
        "style_type[button:pressed,button_exit:pressed;bgcolor=#214867]"..
        "style[close;bgcolor=#36536A]"..
        "style[a1,a2,a3,a4;bgcolor=#236D79;font_size=*1.28]"..
        "style[a1:hovered,a2:hovered,a3:hovered,a4:hovered;bgcolor=#338C93]"..
        body
end
function M.robot(x,y)
    local f={}
    local function box(dx,dy,w,h,c)
        f[#f+1]=("box[%.2f,%.2f;%.2f,%.2f;%s]"):format(x+dx,y+dy,w,h,c)
    end
    box(1.37,0.12,0.18,0.53,"#B8E5F0")
    box(1.23,0,0.46,0.32,"#FFD36B")
    box(0.28,0.62,2.38,1.56,"#5489B1")
    box(0.45,0.78,2.04,1.20,"#142D42")
    box(0.74,1.06,0.46,0.46,"#9BE7EA")
    box(1.73,1.06,0.46,0.46,"#9BE7EA")
    box(1.13,1.70,0.68,0.12,"#FFD36B")
    box(0.03,1.06,0.25,0.68,"#87C4D8")
    box(2.66,1.06,0.25,0.68,"#87C4D8")
    box(1.21,2.18,0.52,0.30,"#87C4D8")
    box(0.55,2.48,1.84,1.22,"#5489B1")
    box(0.82,2.73,1.30,0.70,"#16384D")
    box(1.23,2.86,0.48,0.44,"#FFD36B")
    box(0.15,2.62,0.40,0.88,"#87C4D8")
    box(2.39,2.62,0.40,0.88,"#87C4D8")
    box(0.68,3.70,0.66,0.48,"#87C4D8")
    box(1.60,3.70,0.66,0.48,"#87C4D8")
    return table.concat(f)
end
return M
