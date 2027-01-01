-----------------------------------
-- Area: The Ashu Talif
--   NM: Watch Imp
-----------------------------------
mixins = { require('scripts/mixins/families/imp') }
-----------------------------------
---@type TMobEntity
local entity = {}

-- Watch Imps always open with ancient magic before casting other spells.
local ancientMagic =
{
    xi.magic.spell.FLARE,
    xi.magic.spell.FREEZE,
    xi.magic.spell.TORNADO,
    xi.magic.spell.QUAKE,
    xi.magic.spell.BURST,
    xi.magic.spell.FLOOD,
}

-- Regular spell list, used after a ancient magic has been cast.
local spells =
{
    xi.magic.spell.FLARE,
    xi.magic.spell.FREEZE,
    xi.magic.spell.TORNADO,
    xi.magic.spell.QUAKE,
    xi.magic.spell.BURST,
    xi.magic.spell.FLOOD,
    xi.magic.spell.FIRE_IV,
    xi.magic.spell.BLIZZARD_IV,
    xi.magic.spell.AERO_IV,
    xi.magic.spell.STONE_IV,
    xi.magic.spell.THUNDER_IV,
    xi.magic.spell.WATER_IV,
    xi.magic.spell.FIRAGA_III,
    xi.magic.spell.BLIZZAGA_III,
    xi.magic.spell.AEROGA_III,
    xi.magic.spell.STONEGA_III,
    xi.magic.spell.THUNDAGA_III,
    xi.magic.spell.WATERGA_III,
}

entity.onMobInitialize = function(mob)
    mob:addImmunity(xi.immunity.DARK_SLEEP)
    mob:setMod(xi.mod.HPP, -80)
    mob:setMod(xi.mod.DEFP, -75)
    mob:setMod(xi.mod.MDEF, 40)
    mob:setMod(xi.mod.INT, 8)
    mob:setMobMod(xi.mobMod.MAGIC_COOL, 24)

    mob:addListener('MAGIC_USE', 'WATCH_IMP_MAGIC_USE', function(mobArg)
        mobArg:setLocalVar('hasCast', 1)
    end)
end

entity.onMobSpawn = function(mob)
    mob:setMobMod(xi.mobMod.GIL_MAX, -1)
end

entity.onMobSpellChoose = function(mob, target, spellId)
    if mob:getLocalVar('hasCast') == 0 then
        return ancientMagic[math.randomInt(1, #ancientMagic)]
    end

    return spells[math.randomInt(1, #spells)]
end

entity.onMobDeath = function(mob, player, optParams)
    local instance = mob:getInstance()
    if
        instance and
        (optParams.isKiller or optParams.noKiller)
    then
        instance:setLocalVar(string.format('respawn%d', mob:getID()), instance:getLocalVar('elapsed') + 20)
        instance:setProgress(instance:getProgress() + 1)
    end
end

return entity
