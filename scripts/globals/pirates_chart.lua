-----------------------------------
-- Pirate's Chart
--
-- Trading the chart to the ??? caps the party at level 20 and sends a panicking Tarutaru running about the beach.
-- Three monsters attack 45 seconds later. You get 10 minutes to defeat them.
-- Fishing up snares helps you in the fight against the monsters.
-- Once all 3 monsters are defeated a Barnacled Box appears where the last monster died - the ??? respawns shortly after.
--
-- Everyone taking part has the local var pChartActive, which the core also reads to put snares on the line.
-- TODO: Navmesh issues along the beach may cause monsters to run into the water until it is fixed.
-----------------------------------
-- !additem 1874
-- qm4 : !pos -160.6 4 -131.4 103
-----------------------------------
local ID = zones[xi.zone.VALKURM_DUNES]
-----------------------------------
xi = xi or {}
xi.piratesChart = xi.piratesChart or {}

local eventMusic = 136

local mobIDs =
{
    ID.mob.BEACH_MONK,
    ID.mob.HEIKE_CRAB,
    ID.mob.HOUU_THE_SHOALWADER,
}

-- The Tarutaru panics at each of these, time is the seconds it starts into the cutscene.
local tarutaruLines =
{
    { time = 0,  text = ID.text.RIGHT_OVER_THERE_POINT     },
    { time = 11, text = nil                                },
    { time = 21, text = ID.text.RIGHT_OVER_THERE_POINT + 1 },
    { time = 31, text = ID.text.RIGHT_OVER_THERE_POINT + 2 },
    { time = 41, text = ID.text.RIGHT_OVER_THERE_POINT + 3 },
}

local boxLoot =
{
    {
        { itemId = xi.item.CORAL_FRAGMENT,                       weight =   390 },
        { itemId = xi.item.DRILL_CALAMARY,                       weight =  1920 },
        { itemId = xi.item.DWARF_PUGIL,                          weight =  1150 },
        { itemId = xi.item.HANDFUL_OF_HIGH_QUALITY_PUGIL_SCALES, weight =   390 },
        { itemId = xi.item.ONZ_OF_SALINATOR,                     weight =  1150 },
        { itemId = xi.item.SHALL_SHELL,                          weight =  3850 },
        { itemId = xi.item.ZEBRA_EEL,                            weight =  1150 },
    },

    {
        { itemId = xi.item.ARROWWOOD_LOG,                        weight =  2120 },
        { itemId = xi.item.CORAL_BUTTERFLY,                      weight =  1520 },
        { itemId = xi.item.CORAL_FRAGMENT,                       weight =   300 },
        { itemId = xi.item.DRILL_CALAMARY,                       weight =  1520 },
        { itemId = xi.item.DWARF_PUGIL,                          weight =  1520 },
        { itemId = xi.item.NEBIMONITE,                           weight =   900 },
        { itemId = xi.item.SHALL_SHELL,                          weight =  2120 },
    },

    {
        { itemId = xi.item.FUSCINA,                              weight =  8070 },
        { itemId = xi.item.MERCURIAL_KRIS,                       weight =   320 },
        { itemId = xi.item.PIECE_OF_OXBLOOD,                     weight =  1610 },
    },

    {
        { itemId = xi.item.ALBATROSS_RING_2,                     weight = 10000 },
    },
}

-----------------------------------
-- Event
-----------------------------------

local function getParticipants(npc)
    return utils.filterArray(npc:getZone():getPlayers(), function(_, player)
        return player:getLocalVar('pChartActive') == 1
    end)
end

local function areMobsBeaten()
    return utils.all(mobIDs, function(_, mobID)
        local mob = GetMobByID(mobID)

        return mob ~= nil and mob:getHP() == 0
    end)
end

local function endEvent(message)
    local qm         = GetNPCByID(ID.npc.PIRATE_CHART_QM)
    local shimmering = GetNPCByID(ID.npc.SHIMMERING_POINT)

    if
        not qm or
        not shimmering
    then
        return
    end

    for _, player in ipairs(getParticipants(qm)) do
        if message then
            player:messageSpecial(message)
        end

        player:setLocalVar('pChartActive', 0)
        player:delStatusEffect(xi.effect.LEVEL_RESTRICTION)
        player:changeMusic(xi.musicSlot.ZONE_DAY, 0)
        player:changeMusic(xi.musicSlot.ZONE_NIGHT, 0)
        player:changeMusic(xi.musicSlot.COMBAT_SOLO, 101)
        player:changeMusic(xi.musicSlot.COMBAT_PARTY, 103)
    end

    shimmering:entityAnimationPacket(xi.animationString.SHIMMER_FADE)

    qm:timer(60000, function(qmArg)
        shimmering:setStatus(xi.status.DISAPPEAR)
        qmArg:setStatus(xi.status.NORMAL)
    end)
end

-- Warns each participant every five seconds while they are too far from the Tarutaru.
local function checkDistances(tarutaru)
    if tarutaru:getStatus() ~= xi.status.NORMAL then
        return
    end

    local currentTime = GetSystemTime()

    for _, player in ipairs(getParticipants(tarutaru)) do
        if
            player:checkDistance(tarutaru) > 10 and
            player:getLocalVar('pChartNextWarning') <= currentTime
        then
            player:messageSpecial(ID.text.NO_LONGER_FEEL_CHILL)
            player:setLocalVar('pChartNextWarning', currentTime + 5)
        end
    end

    tarutaru:timer(1000, checkDistances)
end

local function startFight(qm, traderID)
    local trader = GetPlayerByID(traderID)

    if
        not trader or
        not trader:isAlive() or
        trader:getLocalVar('pChartActive') == 0
    then
        endEvent(ID.text.TOO_MUCH_TIME_PASSED)

        return
    end

    for _, mobID in ipairs(mobIDs) do
        SpawnMob(mobID):updateClaim(trader)
    end

    xi.confrontation.start(trader, qm, mobIDs,
    {
        playerList = getParticipants(qm),
        skipSpawn  = true,
        timeLimit  = 600,

        cleanUp = function()
            if not areMobsBeaten() then
                endEvent(ID.text.TOO_MUCH_TIME_PASSED)
            end
        end,
    })
end

-----------------------------------
-- ???
-----------------------------------

xi.piratesChart.onTrade = function(player, npc, trade)
    if
        npc:getStatus() ~= xi.status.NORMAL or
        not npcUtil.tradeMatches(trade, { { xi.item.PIRATES_CHART, 1 } })
    then
        return
    end

    if player:getPartySize() > 3 then
        player:messageSpecial(ID.text.TOO_MANY_IN_PARTY, 3)
    elseif player:checkSoloPartyAlliance() == 2 then
        player:messageSpecial(ID.text.ALLIANCE_NOT_ALLOWED)
    else
        player:messageSpecial(ID.text.RETURN_TO_SEA, xi.item.PIRATES_CHART)
        player:startEvent(14)
    end
end

xi.piratesChart.onEventUpdate = function(player, csid, option, npc)
    local tarutaru   = GetNPCByID(ID.npc.PIRATE_CHART_TARU)
    local shimmering = GetNPCByID(ID.npc.SHIMMERING_POINT)

    if
        csid ~= 14 or
        option ~= 0 or
        npc:getStatus() ~= xi.status.NORMAL or
        not tarutaru or
        not shimmering
    then
        return
    end

    player:updateEvent(0, 0, 0, 0, 0, 0, 0, 0)
    player:tradeComplete()
    tarutaru:setStatus(xi.status.NORMAL)
    shimmering:setStatus(xi.status.NORMAL)

    for _, member in ipairs(player:getParty()) do
        if member:getZoneID() == player:getZoneID() then
            member:setLocalVar('pChartActive', 1)
            member:changeMusic(xi.musicSlot.ZONE_DAY, eventMusic)
            member:changeMusic(xi.musicSlot.ZONE_NIGHT, eventMusic)
            member:changeMusic(xi.musicSlot.COMBAT_SOLO, eventMusic)
            member:changeMusic(xi.musicSlot.COMBAT_PARTY, eventMusic)
            member:delStatusEffectsByFlag(xi.effectFlag.DISPELABLE)
            member:delStatusEffect(xi.effect.RERAISE)
            member:delContainerItems(xi.inv.TEMP_ITEMS)
            member:addStatusEffect(xi.effect.LEVEL_RESTRICTION, { power = 20, origin = player })
        end
    end
end

xi.piratesChart.onEventFinish = function(player, csid, option, npc)
    local tarutaru   = GetNPCByID(ID.npc.PIRATE_CHART_TARU)
    local shimmering = GetNPCByID(ID.npc.SHIMMERING_POINT)

    if
        csid ~= 14 or
        npc:getStatus() ~= xi.status.NORMAL or
        player:getLocalVar('pChartActive') == 0 or
        not tarutaru or
        not shimmering
    then
        return
    end

    npc:setStatus(xi.status.DISAPPEAR)

    shimmering:timer(2000, function(shimmeringArg)
        shimmeringArg:entityAnimationPacket(xi.animationString.SHIMMER)
    end)

    for _, line in ipairs(tarutaruLines) do
        tarutaru:timer(line.time * 1000, function(tarutaruArg)
            if line.text then
                npc:showText(npc, line.text)
            end

            tarutaruArg:sendEmote(npc, xi.emote.PANIC, xi.emoteMode.MOTION, false)
        end)
    end

    tarutaru:timer(43000, function(tarutaruArg)
        npc:showText(npc, ID.text.RIGHT_OVER_THERE_POINT + 4)
        tarutaruArg:messageText(tarutaruArg, ID.text.RIGHT_OVER_THERE_POINT + 5, false)
        tarutaruArg:entityAnimationPacket(xi.animationString.EFFECT_DEATH)
    end)

    checkDistances(tarutaru)

    local traderID = player:getID()

    npc:timer(45000, function(npcArg)
        tarutaru:setStatus(xi.status.DISAPPEAR)
        startFight(npcArg, traderID)
    end)
end

-----------------------------------
-- Monsters
-----------------------------------

xi.piratesChart.onMobSpawn = function(mob)
    mob:setMobMod(xi.mobMod.EXP_BONUS, -100)
    mob:setMobMod(xi.mobMod.NO_DROPS, 1)
    mob:setMobMod(xi.mobMod.GIL_MAX, -1)
    mob:setMobMod(xi.mobMod.IDLE_DESPAWN, 60)
    mob:setMobMod(xi.mobMod.BASE_DAMAGE_MULTIPLIER, 100)
end

xi.piratesChart.onMobFight = function(mob, target)
    if
        mob:getHPP() < 50 and
        mob:getLocalVar('usedTwoHour') == 0
    then
        mob:setLocalVar('usedTwoHour', 1)
        mob:useMobAbility(xi.mobSkill.HUNDRED_FISTS_1)
    end

    -- A snare lowers the multiplier until this time
    if GetSystemTime() > mob:getLocalVar('snareTimeLimit') then
        mob:setMobMod(xi.mobMod.BASE_DAMAGE_MULTIPLIER, 100)
    end
end

xi.piratesChart.onMobDeath = function(mob, player, optParams)
    local box = GetNPCByID(ID.npc.BARNACLED_BOX)

    if
        not box or
        box:getStatus() == xi.status.NORMAL or
        not areMobsBeaten()
    then
        return
    end

    local despawnTime = GetSystemTime() + 180

    box:setLocalVar('opened', 0)
    box:setLocalVar('despawnTime', despawnTime)
    box:teleport(mob:getPos(), mob:getRotPos())
    box:setStatus(xi.status.NORMAL)

    box:timer(180000, function(boxArg)
        if
            boxArg:getLocalVar('opened') == 0 and
            boxArg:getLocalVar('despawnTime') == despawnTime
        then
            boxArg:setStatus(xi.status.DISAPPEAR)
            endEvent()
        end
    end)
end

-----------------------------------
-- Snares
-----------------------------------

xi.piratesChart.onItemCheck = function(target, item, caster)
    if utils.contains(target:getID(), mobIDs) then
        return 0
    end

    return xi.msg.basic.CANNOT_ON_THAT_TARG
end

-----------------------------------
-- Barnacled Box
-----------------------------------

xi.piratesChart.barnacledBoxOnTrigger = function(player, npc)
    if
        player:getLocalVar('pChartActive') == 0 or
        npc:getLocalVar('opened') == 1
    then
        return
    end

    npc:setLocalVar('opened', 1)
    npc:entityAnimationPacket(xi.animationString.OPEN_CRATE_GLOW)

    for _, entry in ipairs(utils.selectFromLootGroups(player, boxLoot)) do
        player:addTreasure(entry.itemId, npc)
    end

    npc:timer(4000, function()
        endEvent()
    end)

    npc:timer(18000, function(npcArg)
        npcArg:entityAnimationPacket(xi.animationString.STATUS_DISAPPEAR)
    end)

    npc:timer(21000, function(npcArg)
        npcArg:setStatus(xi.status.DISAPPEAR)
    end)
end
