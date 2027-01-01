-----------------------------------
-- Area: The Ashu Talif
--   NM: Swiftwinged Gekko
-----------------------------------
mixins = { require('scripts/mixins/families/imp') }
-----------------------------------
---@type TMobEntity
local entity = {}

local spells =
{
    xi.magic.spell.PARALYGA,
    xi.magic.spell.SLEEPGA_II,
    xi.magic.spell.BINDGA,
    xi.magic.spell.GRAVIGA,
}

local escapeRoutes =
{
    [1] =
    {
        { x =  7.5, y = -22.5, z = 23.5 },
        { x =  7.7, y = -23.6, z = 25.8 },
        { x =  7.8, y = -31.3, z = 40.0 },
        { x =  7.8, y = -31.5, z = 43.8 },
        { x =  7.2, y = -31.5, z = 48.0 },
        { x =  3.7, y = -31.5, z = 55.5 },
    },

    [2] =
    {
        { x = -6.0, y = -22.5, z = 22.3 },
        { x = -6.2, y = -23.6, z = 25.8 },
        { x = -6.3, y = -31.2, z = 39.8 },
        { x = -6.0, y = -31.0, z = 43.7 },
        { x = -5.4, y = -31.1, z = 47.5 },
        { x = -1.3, y = -31.5, z = 55.2 },
    },
}

entity.onMobInitialize = function(mob)
    mob:addImmunity(xi.immunity.LIGHT_SLEEP)
    mob:addImmunity(xi.immunity.DARK_SLEEP)
    mob:addImmunity(xi.immunity.PETRIFY)
    mob:addImmunity(xi.immunity.SILENCE)
    mob:addImmunity(xi.immunity.BIND)
    mob:setMod(xi.mod.HPP, 50)
    mob:setMod(xi.mod.MDEF, 30)
    mob:setMod(xi.mod.UFASTCAST, 40)
    mob:setMobMod(xi.mobMod.RUN_SPEED_MULT, 310)

    mob:addListener('MAGIC_START', 'GEKKO_MAGIC_START', function(mobArg)
        mobArg:setLocalVar('hasCast', 1)
    end)
end

entity.onMobSpawn = function(mob)
    mob:setMobMod(xi.mobMod.GIL_MAX, -1)
    mob:setAutoAttackEnabled(false)
    mob:setMagicCastingEnabled(false)
    mob:setMobAbilityEnabled(false)
    mob:setLocalVar('route', math.randomInt(1, 100) <= 67 and 1 or 2)

    local instance = mob:getInstance()
    if instance and instance:getLocalVar('gekkoHP') > 0 then
        mob:setHP(instance:getLocalVar('gekkoHP'))
    end
end

entity.onMobFight = function(mob, target)
    if
        mob:getBattleTime() < 5 or
        xi.combat.behavior.isEntityBusy(mob) or
        (mob:getLocalVar('hasCast') == 1 and mob:isFollowingPath())
    then
        return
    end

    if mob:getLocalVar('hasCast') == 0 then
        mob:castSpell(spells[math.randomInt(1, #spells)], target)
        return
    end

    local isUpstairs = mob:getZPos() >= 24
    if isUpstairs then
        mob:setLocalVar('route', mob:getXPos() > 0 and 1 or 2)
    end

    local route = escapeRoutes[mob:getLocalVar('route')]
    if mob:checkDistance(route[1]) < 3 then
        mob:pathThrough(route, bit.bor(xi.pathflag.RUN, xi.pathflag.SCRIPT, xi.pathflag.COORDS))
        return
    end

    local point = isUpstairs and route[#route] or route[1]
    mob:pathTo(point.x, point.y, point.z, bit.bor(xi.pathflag.RUN, xi.pathflag.SCRIPT))
end

entity.onPathComplete = function(mob)
    local instance = mob:getInstance()
    local route    = escapeRoutes[mob:getLocalVar('route')]
    if
        instance and
        mob:isAlive() and
        mob:getLocalVar('hasCast') == 1 and
        mob:checkDistance(route[#route]) < 3
    then
        instance:setLocalVar('gekkoHP', mob:getHP())
        DespawnMob(mob:getID(), instance)
    end
end

entity.onMobDeath = function(mob, player, optParams)
    local instance = mob:getInstance()
    if instance then
        instance:setLocalVar('gekkoDefeated', 1)
    end
end

return entity
