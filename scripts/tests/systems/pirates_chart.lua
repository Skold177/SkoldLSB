local packetReader = require('scripts.tests.helpers.packet_reader')
local valkID       = zones[xi.zone.VALKURM_DUNES]

describe('Pirate\'s Chart', function()
    ---@type CClientEntityPair
    local player

    local mobIDs =
    {
        valkID.mob.BEACH_MONK,
        valkID.mob.HEIKE_CRAB,
        valkID.mob.HOUU_THE_SHOALWADER,
    }

    local function skipSeconds(seconds)
        for _ = 1, seconds do
            xi.test.world:skipTime(1)
        end
    end

    local function startChart()
        player:addItem(xi.item.PIRATES_CHART)
        player.entities:moveTo('qm4')
        player.actions:tradeNpc('qm4', { xi.item.PIRATES_CHART }, { eventId = 14, updates = { 0 }, finishOption = 0 })
        player.assert:hasEffect(xi.effect.LEVEL_RESTRICTION)
    end

    local function killMobs()
        for _, mobID in ipairs(mobIDs) do
            player:claimAndKillMob(player.entities:get(mobID))
        end
    end

    before_each(function()
        xi.test.world:setSetting('map.FISHING_ENABLE', true)

        player = xi.test.world:spawnPlayer({ zone = xi.zone.VALKURM_DUNES, level = 75 })
        player:setUnkillable(true)

        local systemTime = GetSystemTime()
        local steadyTime = xi.test.world:getSteadyTime()
        stub('GetSystemTime', function()
            return systemTime + math.floor(xi.test.world:getSteadyTime() - steadyTime)
        end)
    end)

    after_each(function()
        xi.test.world:skipTime(46)
        xi.test.world:skipTime(601)
        skipSeconds(5)
        xi.test.world:skipTime(61)
        skipSeconds(5)
    end)

    it('shows the Tarutaru and the shimmering point while the cutscene plays', function()
        player:addItem(xi.item.PIRATES_CHART)
        player.actions:tradeNpc('qm4', { xi.item.PIRATES_CHART })
        player.events:update(14, 0)

        assert(player:isInEvent(), 'Expected the cutscene to still be playing')
        assert(GetNPCByID(valkID.npc.PIRATE_CHART_TARU):getStatus() == xi.status.NORMAL, 'Expected the Tarutaru')
        assert(GetNPCByID(valkID.npc.SHIMMERING_POINT):getStatus() == xi.status.NORMAL, 'Expected the shimmering point')

        player.events:finish(14, 0)
    end)

    it('spawns the mobs 45 seconds in even when the trader walked away', function()
        startChart()
        player.packets:clear()
        player:setPos(-140, 4, -115)
        skipSeconds(40)
        assert(packetReader.saidMessage(player, valkID.text.NO_LONGER_FEEL_CHILL), 'Expected the distance warning')

        for _, mobID in ipairs(mobIDs) do
            assert(not player.entities:get(mobID):isSpawned(), 'Expected no mobs yet')
        end

        skipSeconds(7)

        for _, mobID in ipairs(mobIDs) do
            player.entities:get(mobID).assert:isSpawned()
        end

        player.assert:hasEffect(xi.effect.LEVEL_RESTRICTION)
        assert(player:getLocalVar('pChartActive') == 1, 'Expected snares to stay fishable')
    end)

    it('ends with a message when the time limit runs out', function()
        startChart()
        skipSeconds(47)
        player.packets:clear()
        xi.test.world:skipTime(601)
        skipSeconds(5)

        assert(packetReader.saidMessage(player, valkID.text.TOO_MUCH_TIME_PASSED), 'Expected the time limit message')
        player.assert.no:hasEffect(xi.effect.LEVEL_RESTRICTION)
        assert(player:getLocalVar('pChartActive') == 0, 'Expected the event to end')
    end)

    it('does not count mobs that despawned idle as beaten', function()
        startChart()
        skipSeconds(47)
        player.packets:clear()

        for _, mobID in ipairs(mobIDs) do
            DespawnMob(mobID)
        end

        skipSeconds(8)

        assert(packetReader.saidMessage(player, valkID.text.TOO_MUCH_TIME_PASSED), 'Expected the event to be lost')
        player.assert.no:hasEffect(xi.effect.LEVEL_RESTRICTION)
        assert(player.entities:get('Barnacled_Box'):getStatus() == xi.status.DISAPPEAR, 'Expected no box')
    end)

    it('lets a party member open the box', function()
        local ally = xi.test.world:spawnPlayer({ zone = xi.zone.VALKURM_DUNES, level = 75 })
        player.actions:inviteToParty(ally)
        ally.actions:acceptPartyInvite()
        ally:setUnkillable(true)

        startChart()
        skipSeconds(47)
        killMobs()
        skipSeconds(3)

        local box = ally.entities:get('Barnacled_Box')
        assert(box:getStatus() == xi.status.NORMAL, 'Expected the box')

        ally.entities:gotoAndTrigger('Barnacled_Box')
        assert(box:getLocalVar('opened') == 1, 'Expected the box to open')

        skipSeconds(5)
        player.assert.no:hasEffect(xi.effect.LEVEL_RESTRICTION)
        ally.assert.no:hasEffect(xi.effect.LEVEL_RESTRICTION)
    end)

    it('is not ended by the box of an earlier chart', function()
        startChart()
        skipSeconds(47)
        killMobs()
        skipSeconds(3)
        player.entities:gotoAndTrigger('Barnacled_Box')
        skipSeconds(70)
        player.assert.no:hasEffect(xi.effect.LEVEL_RESTRICTION)

        startChart()
        skipSeconds(120)
        player.assert:hasEffect(xi.effect.LEVEL_RESTRICTION)
        assert(player:getLocalVar('pChartActive') == 1, 'Expected the second chart to keep running')
    end)
end)
