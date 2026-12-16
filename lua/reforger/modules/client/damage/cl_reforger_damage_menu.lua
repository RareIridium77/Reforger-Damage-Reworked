--[[-------------------------------------------------------------------------
    [Reforger] Damage Reworked

    Component damage for LVS, Glide and Simfphys.

    Created by RareIridium77
    https://github.com/RareIridium77

-------------------------------------------------------------------------]]

if not Reforger.Menu then return end -- old Reforger Base, no menu

-- Prefixes are exact on purpose: Base also has convars that start with "damage"
Reforger.Menu.AddPage("damage", {
    title = "Damage Reworked",
    order = 20,
    prefixes = {
        "gibs", "damage.mine", "damage.chance", "damage.lvs", "damage.glide", "damage.simfphys",
    },
})
