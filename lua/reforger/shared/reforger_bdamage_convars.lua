--[[-------------------------------------------------------------------------
    [Reforger] Damage Reworked

    Component damage for LVS, Glide and Simfphys.

    Created by RareIridium77
    https://github.com/RareIridium77

-------------------------------------------------------------------------]]

if SERVER and Reforger then
    local createCvar = Reforger.CreateConvar
    createCvar("gibs.physgun", "1", "Allow to pick up vehicle gibs with physgun (server)", 0, 1) -- new feature 2026-02
    createCvar("gibs.keep", "1", "Keep vehicle gibs longer, see gibs.time and gibs.max (server)", 0, 1)
    createCvar("gibs.freeze", "0", "Freeze vehicle gibs (ONLY LVS)", 0, 1)
    createCvar("gibs.delay", "30", "Delay to remove gibs when they are not kept (ONLY LVS)", 1, 120)

    createCvar("damage.mine.multiplier", "0.25", "1 - means full damage less value - less damage (server)", 0.01, 5)
    createCvar("damage.mine.max", "100", "Maximum damage for mines (server)", 1, 99999)
    createCvar("damage.mine.min", "1", "Minimum damage for mines (server)", 1, 99999)

    createCvar("damage.chance.innerfire", "0.5", "Enhance damage from inner fire (ONLY LVS)", 0, 1)
    createCvar("damage.chance.explode.armored", "0.5", "Chance to explode armored vehicles (ONLY LVS)", 0.25, 1)
    createCvar("damage.chance.explode.unarmored", "0.5", "Chance to explode unarmored vehicles (ONLY LVS)", 0.25, 1)

    -- Numeric tunables. The tables read the convars live, code uses plain fields.
    local convarTable = Reforger.ConvarTable

    -- HasVersion is in Base since 0.8.1 too
    if not Reforger.HasVersion or not Reforger.HasVersion("0.8.1") then
        ErrorNoHalt("[Reforger] Damage Reworked needs Reforger Base 0.8.1 or newer.\n")
        if not convarTable then return end -- older than 0.5.0, nothing works
    end

    local Config = {}

    Config.LVSDamage = convarTable("damage.lvs.scale", {
        { "light",      "light",      1.25, "Damage multiplier, light vehicles", 0 },
        { "plane",      "plane",      1.8,  "Damage multiplier, planes", 0 },
        { "helicopter", "helicopter", 1.2,  "Damage multiplier, helicopters", 0 },
        { "armored",    "armored",    1.2,  "Damage multiplier, armored vehicles", 0 },
        { "undefined",  "undefined",  1,    "Damage multiplier, other vehicles", 0 },
    })

    Config.LVSInstantKill = convarTable("damage.lvs.instantkill", {
        { "light",      "light",      0.85, "Chance of an instant explosion from a blast, light vehicles", 0, 1 },
        { "plane",      "plane",      0.7,  "Chance of an instant explosion from a blast, planes", 0, 1 },
        { "helicopter", "helicopter", 0.5,  "Chance of an instant explosion from a blast, helicopters", 0, 1 },
        { "armored",    "armored",    0,    "Chance of an instant explosion from a blast, armored vehicles", 0, 1 },
        { "undefined",  "undefined",  1,    "Chance of an instant explosion from a blast, other vehicles", 0, 1 },
    })

    Config.LVS = convarTable("damage.lvs", {
        { "RandomMin",         "random.min",            0.085, "Minimal random multiplier of LVS bullets and shells", 0 },
        { "RandomMax",         "random.max",            0.4,   "Maximal random multiplier of LVS bullets and shells", 0 },
        { "OtherScale",        "other.scale",           1,     "Multiplier of everything else: collisions, explosions, fire, usual bullets. 0.25 = like before this setting", 0 },
        { "ArmorReduction",    "armor.reduction",       1,     "Usual bullets do 10% of damage to LVS vehicles without heavy armor, like in LVS itself. The crew gets full damage. 1/0", 0, 1 },
        { "EngineDying",       "dying.engine",          0.35,  "Part of engine health below which the engine counts as dying", 0, 1 },
        { "VehicleDying",      "dying.vehicle",         0.15,  "Part of health below which the vehicle counts as dying", 0, 1 },
        { "DyingScaleParts",   "dying.scale",           0.085, "Damage multiplier for a dying vehicle that is not on fire", 0 },
        { "DyingScaleOther",   "dying.scale.other",     0.1,   "Damage multiplier for a dying vehicle in the other cases", 0 },
        { "DyingScaleFinal",   "dying.scale.final",     0.85,  "Extra multiplier for a dying vehicle without a critical hit", 0 },
        { "DyingPartsLimit",   "dying.parts.limit",     0.6,   "Parts are hit only below this part of current health", 0 },
        { "DyingPartsChance",  "dying.parts.chance",    0.5,   "Chance that parts of a dying vehicle are hit", 0, 1 },
        { "DyingPartsScale",   "dying.parts.scale",     0.95,  "Damage multiplier for those parts", 0 },
        { "PartsMax",          "parts.max",             100,   "Maximal damage to parts per hit", 0 },
        { "FireAmmorack",      "fire.ammorack.chance",  0.5,   "Chance that fire damages the ammorack", 0, 1 },
        { "FirePartsChance",   "fire.parts.chance",     0.85,  "Chance that fire damages parts", 0, 1 },
        { "FirePartsScale",    "fire.parts.scale",      0.5,   "Fire damage multiplier for parts", 0 },
        { "FireEngineHealth",  "fire.engine.health",    0.1,   "A dying engine ignites the vehicle below this part of health", 0, 1 },
        { "SmallScale",        "small.scale",           0.325, "Small arms damage multiplier", 0 },
        { "SmallMin",          "small.min",             0.5,   "Minimal small arms damage", 0 },
        { "WeakLimit",         "weak.limit",            10,    "Damage below this is raised (not for small arms)", 0 },
        { "WeakScale",         "weak.scale",            1.5,   "How much weak damage is raised", 0 },
        { "OneShotMin",        "oneshot.min",           0.1,   "One shot protection of armor: lower clamp, part of current health", 0, 1 },
        { "OneShotMax",        "oneshot.max",           0.95,  "One shot protection of armor: upper clamp, part of current health", 0, 1 },
        { "CookoffDamage",     "cookoff.damage",        70,    "Fire damage from which a hit counts as an ammorack explosion", 0 },
        { "CookoffScale",      "cookoff.scale",         1.5,   "Damage multiplier when the ammorack is destroyed", 0 },
        { "CookoffScaleDying", "cookoff.scale.dying",   1,     "The same for a dying vehicle", 0 },
        { "CookoffFireChance", "cookoff.fire.chance",   0.25,  "Chance of an inner fire when the ammorack is destroyed", 0, 1 },
        { "InnerFireHealth",   "innerfire.health",      -10,   "Inner fire is possible below this health without a blast" },
        { "InnerFireChance",   "innerfire.chance",      0.5,   "Chance to try an inner fire on a dying vehicle", 0, 1 },
        { "InnerFireShort",    "innerfire.count.short", 1,     "Renewals of a short inner fire", 1 },
        { "InnerFireCritical", "innerfire.count.crit",  5,     "Renewals of an inner fire after a critical hit", 1 },
        { "InnerFireArmored",  "innerfire.count.armor", 4,     "Renewals of an inner fire before an armored vehicle explodes", 1 },
        { "InnerFireWreck",    "innerfire.count.wreck", 8,     "Renewals of an inner fire of a wreck that did not explode", 1 },
        { "WreckDelayMin",     "wreck.delay.min",       5,     "Minimal delay before a burning wreck explodes, seconds", 0 },
        { "WreckDelayMax",     "wreck.delay.max",       20,    "Maximal delay before a burning wreck explodes, seconds", 0 },
        { "ExplodeSpeed",      "explode.speed",         200,   "Explosion delay grows by a second per this speed, units/s", 1 },
        { "ExplodeDelayMin",   "explode.delay.min",     1.5,   "Minimal explosion delay, seconds", 0 },
        { "ExplodeDelayMax",   "explode.delay.max",     16,    "Maximal explosion delay, seconds", 0 },
        { "ExplodeFireScale",  "explode.fire.scale",    4,     "Explosion delay multiplier for a burning armored vehicle", 0 },
        { "ExplodeArmorMin",   "explode.armor.min",     10,    "Minimal explosion delay of armor with an intact ammorack, seconds", 0 },
        { "ExplodeArmorMax",   "explode.armor.max",     15,    "Maximal explosion delay of armor with an intact ammorack, seconds", 0 },
        { "GibFreezeDelay",    "gibs.freeze.delay",     5,     "Delay before gibs are frozen, seconds", 0 },
    })

    Config.Gibs = convarTable("gibs", {
        { "Time", "time", 120, "Seconds kept gibs stay, 0 = until there are too many", 0 },
        { "Max",  "max",  60,  "Kept gibs on the map, the oldest are removed first. 0 = no limit", 0 },
    })

    Config.Fire = convarTable("damage.fire", {
        { "CrewScale", "crew.scale", 0.2, "How much damage of a vehicle fire the people inside get, bots and players. 1 = all of it", 0 },
    })

    Config.Glide = convarTable("damage.glide", {
        { "SmallCar",         "small.car",         0.05,  "Small arms damage multiplier, cars", 0 },
        { "SmallMotorcycle",  "small.motorcycle",  0.05,  "Small arms damage multiplier, motorcycles", 0 },
        { "SmallTank",        "small.tank",        0.05,  "Small arms damage multiplier, tanks", 0 },
        { "SmallHelicopter",  "small.helicopter",  0.075, "Small arms damage multiplier, helicopters", 0 },
        { "SmallPlane",       "small.plane",       0.075, "Small arms damage multiplier, planes", 0 },
        { "SmallBoat",        "small.boat",        0.05,  "Small arms damage multiplier, boats", 0 },
        { "SmallUndefined",   "small.undefined",   0.05,  "Small arms damage multiplier, other vehicles", 0 },
        { "SmallKeepHealth",  "small.keephealth",  3.5,   "Small arms cannot finish a vehicle below this health", 0 },
        { "Blast",            "blast",             0.65,  "Blast damage multiplier", 0 },
        { "EngineMotorcycle", "engine.motorcycle", 3,     "Engine damage multiplier, motorcycles", 0 },
        { "FireHealth",       "fire.health",       0.45,  "Part of health below which a vehicle burns", 0, 1 },
        { "FireHealthLight",  "fire.health.light", 0.99,  "The same for motorcycles and boats", 0, 1 },
    })

    Config.Simfphys = convarTable("damage.simfphys", {
        { "Projectile",       "projectile",         0.15,  "Damage multiplier of Simfphys tank projectiles", 0 },
        { "Blast",            "blast",              0.75,  "Blast damage multiplier", 0 },
        { "SmallMin",         "small.min",          2,     "Minimal small arms damage", 0 },
        { "SmallMax",         "small.max",          5,     "Maximal small arms damage", 0 },
        { "SmallKeepHealth",  "small.keephealth",   3.5,   "Small arms cannot finish a vehicle below this health", 0 },
        { "InnerFireHealth",  "innerfire.health",   0.3,   "A blast can start an inner fire below this part of health", 0, 1 },
        { "InnerFireChance",  "innerfire.chance",   0.4,   "Chance of that inner fire", 0, 1 },
        { "CriticalHealth",   "critical.health",    0.15,  "Part of health below which the hitmarker is critical", 0, 1 },
        { "FireHealth",       "fire.health",        0.135, "Part of health below which a vehicle burns", 0, 1 },
        { "CollisionScale",   "collision.scale",    0.15,  "Collision damage multiplier", 0 },
        { "CollisionDelay",   "collision.delay",    0.2,   "Minimal time between collisions, seconds", 0 },
        { "SpeedMin",         "collision.speed.min",    60,   "Collisions slower than this are ignored, units/s", 0 },
        { "SpeedLight",       "collision.speed.light",  250,  "Speed of a light collision, units/s", 0 },
        { "SpeedMedium",      "collision.speed.medium", 500,  "Speed of a medium collision, units/s", 0 },
        { "SpeedHard",        "collision.speed.hard",   1000, "Speed of a hard collision, units/s", 0 },
        { "DivLight",         "collision.div.light",    28,   "Light collision damage = speed / this", 0.1 },
        { "DivMedium",        "collision.div.medium",   14,   "Medium collision damage = speed / this", 0.1 },
        { "DivHard",          "collision.div.hard",     7,    "Hard collision damage = speed / this", 0.1 },
        { "HurtMedium",       "collision.hurt.medium",  2,    "Damage to players in a medium collision", 0 },
        { "HurtHard",         "collision.hurt.hard",    5,    "Damage to players in a hard collision", 0 },
    })

    Reforger.DamageConfig = Config
end
