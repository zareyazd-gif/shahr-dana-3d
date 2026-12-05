-- User-initiated local playback. Text guide always remains available.
local M={}
function M.new(mt,modpath)
    local self={}
    local handles={}
    local allowed={
        dana_guide_fa=true,dana_quran_fatiha=true,dana_quran_ikhlas=true,
        dana_praise_1=true,dana_praise_2=true,dana_praise_3=true,dana_retry=true,
    }
    function self.available(clip)
        clip=clip or "dana_guide_fa"
        if not allowed[clip] then return false end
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
    function self.play(name,clip)
        clip=clip or "dana_guide_fa"
        if not self.available(clip) then return false end
        self.stop(name)
        local ok,h=pcall(mt.sound_play,clip,{to_player=name,gain=0.8,loop=false})
        if not ok or not h then return false end
        handles[name]=h
        return true
    end
    return self
end
return M
