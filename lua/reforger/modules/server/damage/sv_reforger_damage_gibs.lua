--[[-------------------------------------------------------------------------
    [Reforger] Damage Reworked

    Component damage for LVS, Glide and Simfphys.

    Created by RareIridium77
    https://github.com/RareIridium77

-------------------------------------------------------------------------]]

--[[
    Kept gibs (reforger.gibs.keep 1) of all bases
    - They stay longer than the bases want, but not for ever: players and bots walk into them and every one is an entity
    - Removed when they are too old or there are too many of them, the oldest first
]]

local RDamage = Reforger.Damage
local CHECK_INTERVAL = 1 -- seconds

local gibs = {} -- { ent, time }, the oldest first

local function StopThinking()
    return false
end

function RDamage.KeepGib(gib)
    gib.reforgerGib = true
    gib.Think = StopThinking -- the base removes it there

    table.insert(gibs, { ent = gib, time = CurTime() })
end

local function RemoveOldGibs()
    local cfg, now = Reforger.DamageConfig.Gibs, CurTime()

    for i = #gibs, 1, -1 do
        if not IsValid(gibs[i].ent) then table.remove(gibs, i) end
    end

    while gibs[1] do
        local isOld = cfg.Time > 0 and now - gibs[1].time > cfg.Time
        local isTooMany = cfg.Max > 0 and #gibs > cfg.Max
        if not isOld and not isTooMany then return end

        table.remove(gibs, 1).ent:Remove()
    end
end

timer.Create("Reforger.RemoveOldGibs", CHECK_INTERVAL, 0, RemoveOldGibs)
