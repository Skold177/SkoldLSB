-----------------------------------
-- Area: The Ashu Talif (Scouting the Ashu Talif)
--  Mob: Ashu Talif Crew
-----------------------------------
local ID = zones[xi.zone.THE_ASHU_TALIF]
-----------------------------------
---@type TMobEntity
local entity = {}

entity.onMobInitialize = function(mob)
    mob:addImmunity(xi.immunity.LIGHT_SLEEP)
    mob:addImmunity(xi.immunity.DARK_SLEEP)
    mob:addImmunity(xi.immunity.PETRIFY)
    mob:addImmunity(xi.immunity.TERROR)
    mob:addImmunity(xi.immunity.PLAGUE)
    mob:setMod(xi.mod.HPP, -90)
    mob:setMod(xi.mod.DEFP, -75)
    mob:setMod(xi.mod.MDEF, 40)
    mob:setMod(xi.mod.UDMGPHYS, -1250)
    mob:setMobMod(xi.mobMod.GA_CHANCE, 6)
    mob:setMobMod(xi.mobMod.BUFF_CHANCE, 30)
end

entity.onMobSpawn = function(mob)
    mob:setMobMod(xi.mobMod.GIL_MAX, -1)
    mob:setMagicCastingEnabled(false)
    mob:timer(4500, function(mobArg)
        mobArg:setMagicCastingEnabled(true)
    end)
end

entity.onMobDeath = function(mob, player, optParams)
    local instance = mob:getInstance()
    if
        instance and
        (optParams.isKiller or optParams.noKiller)
    then
        local slot     = mob:getID() - ID.mob.SCOUTING_CREW_OFFSET
        local nextSlot = slot - slot % 3 + (slot + 1) % 3

        instance:setLocalVar(string.format('respawn%d', ID.mob.SCOUTING_CREW_OFFSET + nextSlot), instance:getLocalVar('elapsed') + 20)
        instance:setProgress(instance:getProgress() + 1)
    end
end

return entity
