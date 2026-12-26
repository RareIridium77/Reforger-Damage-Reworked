--[[-------------------------------------------------------------------------
    [Reforger] Damage Reworked

    Component damage for LVS, Glide and Simfphys.

    Created by RareIridium77
    https://github.com/RareIridium77

-------------------------------------------------------------------------]]

local RDamage = Reforger.Damage

-- Fire of a vehicle hurts everybody inside, bots need time to get out. An ammorack of LVS that blows up kills the crew past this.
function RDamage.ApplyCrewFireDamage(vehicle, dmginfo)
    local damage = dmginfo:GetDamage()

    dmginfo:SetDamage(damage * Reforger.DamageConfig.Fire.CrewScale)
    RDamage.ApplyPlayersDamage(vehicle, dmginfo)
    dmginfo:SetDamage(damage) -- the vehicle itself gets all of it
end
