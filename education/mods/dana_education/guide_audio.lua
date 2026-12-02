-- User-initiated local playback. Text guide always remains available.
local M={}
function M.new(mt,modpath)
    local self={}
    local handles={}
    local clip="dana_guide_fa"
    function self.available()
        if not mt.sound_play or not mt.sound_stop then return false end
        local f=io.open(modpath.."/sounds/"..clip..".ogg","rb")
        if not f then return false end
        f:close()
        return true
    end
    function self.stop(name)
        local h=handles[name]
        handles[name]=nil
        if h and mt.sound_stop then pcall(mt.sound_stop,h) end
    end
    function self.play(name)
        if not self.available() then return false end
        self.stop(name)
        local ok,h=pcall(mt.sound_play,clip,{to_player=name,gain=0.8,loop=false})
        if not ok or not h then return false end
        handles[name]=h
        return true
    end
    return self
end
return M
