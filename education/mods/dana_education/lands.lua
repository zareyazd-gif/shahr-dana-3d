-- Eight educational regions mapped onto existing Glitch levels, not new maps.
-- Each region has four optional question stages. Original world transitions
-- and all prior stage reward keys are preserved.
local M = {
    {name="سرزمین آغاز", levels={"void","playground"}},
    {name="شهر مرکزی", levels={"hub"}},
    {name="سرزمین حرکت", levels={"powerslide_playground","powerslide_temple"}},
    {name="سرزمین شیب‌ها", levels={"tallslope_temple"}},
    {name="سرزمین برج و پرش", levels={"tower","jumppad_temple"}},
    {name="سرزمین لوله‌ها و صعود", levels={"pipes","climb_temple"}},
    {name="سرزمین دوردست", levels={"farlands"}},
    {name="سرزمین هسته و روشنایی", levels={"core","noise"}},
}
local lookup={}
for i,land in ipairs(M) do
    for _,level in ipairs(land.levels) do
        assert(not lookup[level])
        lookup[level]=i
    end
end
function M.find(level) return lookup[level] end
return M
