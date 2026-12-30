--[[-------------------------------------------------------------------------
    [Reforger] Damage Reworked

    Component damage for LVS, Glide and Simfphys.

    Created by RareIridium77
    https://github.com/RareIridium77

-------------------------------------------------------------------------]]

if not Reforger.Menu then return end -- old Reforger Base, no menu

-- Prefixes are exact on purpose: Base also has convars that start with "damage"
-- Sections of the window, main ones are shown first.
local SECTIONS = {
    { title = "LVS", prefixes = { "damage.lvs" },
        main = { "damage.lvs.other.scale", "damage.lvs.armor.reduction", "damage.lvs.random.min", "damage.lvs.random.max", "damage.lvs.small.scale" } },
    { title = "Glide", prefixes = { "damage.glide" },
        main = { "damage.glide.blast", "damage.glide.fire.health", "damage.glide.small.keephealth", "damage.glide.engine.motorcycle" } },
    { title = "Simfphys", prefixes = { "damage.simfphys" },
        main = { "damage.simfphys.projectile", "damage.simfphys.blast", "damage.simfphys.collision.scale", "damage.simfphys.fire.health" } },
    { title = "#reforger_damage_reworked.fire", prefixes = { "damage.fire" }, main = { "damage.fire.crew.scale" } },
    { title = "#reforger_damage_reworked.mines_and_chances", prefixes = { "damage.mine", "damage.chance" } },
    { title = "#reforger_damage_reworked.gibs", prefixes = { "gibs" }, main = { "gibs.keep", "gibs.time", "gibs.max" } },
}

-- Quick menu on C.
local QUICK = {
    { convar = "gibs.keep" },
    { convar = "gibs.physgun" },
    { convar = "damage.lvs.other.scale" },
}

Reforger.Menu.AddPage("damage", {
    title = "Damage Reworked",
    order = 20,
    icon = "icon16/bomb.png",
    sections = SECTIONS,
    quick = QUICK,
    prefixes = {
        "gibs", "damage.mine", "damage.chance", "damage.fire", "damage.lvs", "damage.glide", "damage.simfphys",
    },
})
