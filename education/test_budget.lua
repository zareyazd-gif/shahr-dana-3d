local m = dofile("education/mods/dana_education/budget.lua")
local s = {day="2026-11-29", used=0}
assert(not m.advance(s,s.day,2399))
assert(m.advance(s,s.day,1))
assert(m.advance(s,s.day,100) and s.used==2400)
assert(not m.advance(s,"2026-11-30",1) and s.used==1)
assert(not m.advance(s,s.day,-10) and s.used==1)
print("PASS: daily budget boundary, cap, reset and negative delta")
