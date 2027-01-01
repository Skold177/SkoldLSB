local instances = require('scripts.tests.helpers.instances')

local questLog = xi.questLog.AHT_URHGAN
local questId  = xi.quest.id.ahtUrhgan.SCOUTING_THE_ASHU_TALIF

describe('Scouting the Ashu Talif', function()
    describe('Halshaob', function()
        ---@type CClientEntityPair
        local player

        before_each(function()
            player = xi.test.world:spawnPlayer({ zone = xi.zone.NASHMAU, level = 75 })
            player:addItem(xi.item.IMPERIAL_BRONZE_PIECE, 6)
        end)

        local function accept()
            player:addMission(xi.mission.log_id.TOAU, xi.mission.id.toau.GUESTS_OF_THE_EMPIRE)
            player:completeMission(xi.mission.log_id.TOAU, xi.mission.id.toau.GUESTS_OF_THE_EMPIRE)
            player.entities:gotoAndTrigger('Halshaob', { eventId = 300 })
            player.actions:tradeNpc('Halshaob', { { itemId = xi.item.IMPERIAL_BRONZE_PIECE, quantity = 3 } }, { eventId = 302 })
        end

        it('has nothing to offer before the audience with the Empress', function()
            player.entities:gotoAndTrigger('Halshaob', { eventId = 299 })
        end)

        it('hands out the mission for three bronze pieces', function()
            accept()
            player.assert:hasQuest(questLog, questId)
            assert(player:getItemCount(xi.item.IMPERIAL_BRONZE_PIECE) == 3, 'The wrong number of pieces was taken')
            player.entities:gotoAndTrigger('Halshaob', { eventId = 301 })
        end)

        it('hands out one mission per day', function()
            accept()
            xi.quest.setVar(player, questLog, questId, 'Prog', 1)
            player.actions:tradeNpc('Halshaob', { { itemId = xi.item.IMPERIAL_BRONZE_PIECE, quantity = 3 } })
            player.events:expectNotInEvent()
            assert(player:getItemCount(xi.item.IMPERIAL_BRONZE_PIECE) == 3, 'A second trade was taken on the same day')
        end)
    end)

    describe('Aboard the ship', function()
        ---@type CClientEntityPair
        local player
        local instance
        local ID = zones[xi.zone.THE_ASHU_TALIF]

        before_each(function()
            player = xi.test.world:spawnPlayer({ zone = xi.zone.ARRAPAGO_REEF, level = 75 })
            player:addQuest(questLog, questId)
            xi.quest.setVar(player, questLog, questId, 'Prog', 2)
            player.entities:gotoAndTrigger('Cutter')
            player.events:update(221, 0)
            instances.awaitCreation(player, xi.zone.THE_ASHU_TALIF, 'scouting_the_ashu_talif')
            player.events:finish(221, 4)
            instance = instances.arrive(player, xi.zone.THE_ASHU_TALIF)
        end)

        it('opens with three crew after a minute', function()
            assert(instances.countAlive(instance) == 0, 'Mobs are up before the first wave')
            xi.test.world:skipTime(65)
            assert(instances.countAlive(instance) == 3, string.format('%d mobs are alive in the first wave', instances.countAlive(instance)))
        end)

        it('keeps the crew untargetable until they can fight', function()
            local mob = GetMobByID(ID.mob.SCOUTING_CREW_OFFSET + 6, instance)
            for _ = 1, 65 do
                xi.test.world:skipTime(1)

                if mob:isSpawned() then
                    break
                end
            end

            assert(mob:isSpawned() and mob:getUntargetable(), 'The crew can be targeted as soon as they spawn')

            for _ = 1, 5 do
                xi.test.world:skipTime(1)
            end

            assert(not mob:getUntargetable(), 'The crew never became targetable')
        end)

        it('drops no gil', function()
            for _, mobId in ipairs({ ID.mob.SCOUTING_CREW_OFFSET, ID.mob.WATCH_IMP_OFFSET, ID.mob.SWIFTWINGED_GEKKO }) do
                SpawnMob(mobId, instance)
                assert(GetMobByID(mobId, instance):getMobMod(xi.mobMod.GIL_MAX) == -1, 'A mob can drop gil')
            end
        end)

        it('sends the second wave once the first is dead', function()
            xi.test.world:skipTime(65)
            for _, offset in ipairs({ 6, 10, 14 }) do
                player:claimAndKillMob(GetMobByID(ID.mob.SCOUTING_CREW_OFFSET + offset, instance))
            end

            for _ = 1, 14 do
                xi.test.world:skipTime(1)
            end

            assert(instance:getStage() == 2, string.format('The instance is on wave %d', instance:getStage()))
            assert(instances.countAlive(instance) == 5, string.format('%d mobs are alive in the second wave', instances.countAlive(instance)))
        end)

        it('hands out supplies twice without doubling up', function()
            for _, progress in ipairs({ 35, 71 }) do
                instance:setProgress(progress)
                for _ = 1, 8 do
                    xi.test.world:skipTime(1)
                end

                for _, itemId in ipairs({ xi.item.DAEDALUS_WING, xi.item.VILE_ELIXIR_P1, xi.item.REVITALIZER }) do
                    assert(player:getItemCount(itemId) == 1, string.format('The player holds %d of item %d', player:getItemCount(itemId), itemId))
                end
            end
        end)

        it('links everyone near a fight at once', function()
            player:setPos(5, -22.5, 3)
            xi.test.world:skipTime(65)

            for _ = 1, 4 do
                xi.test.world:skipTime(1)
            end

            for _, offset in ipairs({ 6, 10, 14 }) do
                assert(GetMobByID(ID.mob.SCOUTING_CREW_OFFSET + offset, instance):isEngaged(), string.format('Crew %d did not join the fight', offset))
            end
        end)

        it('leaves the crew idle when an injured player is over 15 yalms away', function()
            player:setPos(-9, -22.5, 40)
            player:setHP(math.floor(player:getMaxHP() / 2))
            xi.test.world:skipTime(65)

            for _ = 1, 20 do
                xi.test.world:skipTime(1)
            end

            for _, offset in ipairs({ 6, 10, 14 }) do
                assert(not GetMobByID(ID.mob.SCOUTING_CREW_OFFSET + offset, instance):isEngaged(), string.format('Crew %d noticed a distant player', offset))
            end
        end)

        it('makes the crew immune to sleep', function()
            xi.test.world:skipTime(65)
            local mob = GetMobByID(ID.mob.SCOUTING_CREW_OFFSET + 6, instance)
            assert(mob and mob:hasImmunity(xi.immunity.LIGHT_SLEEP) and mob:hasImmunity(xi.immunity.DARK_SLEEP))
        end)

        it('scales the crew down and gives each job its own attacks', function()
            xi.test.world:skipTime(65)

            local monk   = GetMobByID(ID.mob.SCOUTING_CREW_OFFSET + 6, instance)
            local mage   = GetMobByID(ID.mob.SCOUTING_CREW_OFFSET + 10, instance)
            local ranger = GetMobByID(ID.mob.SCOUTING_CREW_OFFSET + 14, instance)

            for _, mob in ipairs({ monk, mage, ranger }) do
                assert(mob:getMaxHP() > 400 and mob:getMaxHP() < 520, string.format('A crew member has %d HP', mob:getMaxHP()))
            end

            assert(ranger:isRangedAttackEnabled(), 'The ranger cannot shoot')
            assert(not monk:isRangedAttackEnabled() and not mage:isRangedAttackEnabled(), 'Only rangers shoot')
        end)

        it('gives the crew and imps little defence but high magic defence', function()
            local expected =
            {
                { id = ID.mob.SCOUTING_CREW_OFFSET + 6,  maxDefence = 90,  magicDefence = 40, physicalTaken = -1250 },
                { id = ID.mob.SCOUTING_CREW_OFFSET + 10, maxDefence = 90,  magicDefence = 52, physicalTaken = -1250 },
                { id = ID.mob.SCOUTING_CREW_OFFSET + 14, maxDefence = 90,  magicDefence = 40, physicalTaken = -1250 },
                { id = ID.mob.WATCH_IMP_OFFSET,          maxDefence = 120, magicDefence = 40, physicalTaken = 0     },
                { id = ID.mob.SWIFTWINGED_GEKKO,         maxDefence = 330, magicDefence = 30, physicalTaken = 0     },
            }

            for _, entry in ipairs(expected) do
                SpawnMob(entry.id, instance)
                local mob = GetMobByID(entry.id, instance)
                assert(mob:getStat(xi.mod.DEF) <= entry.maxDefence, string.format('Mob %d has %d defence', entry.id, mob:getStat(xi.mod.DEF)))
                assert(mob:getMod(xi.mod.MDEF) == entry.magicDefence, string.format('Mob %d has %d magic defence', entry.id, mob:getMod(xi.mod.MDEF)))
                assert(mob:getMod(xi.mod.UDMGPHYS) == entry.physicalTaken, string.format('Mob %d has %d physical damage taken', entry.id, mob:getMod(xi.mod.UDMGPHYS)))
            end
        end)

        it('leaves one lockbox when Gekko got away', function()
            instance:complete()

            assert(GetNPCByID(ID.npc.SCOUTING_LOCKBOX, instance):getStatus() == xi.status.NORMAL, 'The lockbox did not appear')
            assert(GetNPCByID(ID.npc.GEKKO_LOCKBOX, instance):getStatus() ~= xi.status.NORMAL, 'The second lockbox appeared without a kill')
        end)

        it('fills the treasure pool from the lockbox once', function()
            instance:complete()

            local lockbox = GetNPCByID(ID.npc.SCOUTING_LOCKBOX, instance)
            player.entities:gotoAndTrigger(lockbox)

            local count     = 0
            local shurikens = 0
            for _, item in pairs(player:getTreasurePool():getItems()) do
                if item.id ~= 0 then
                    count = count + 1
                end

                if item.id == xi.item.KOGA_SHURIKEN then
                    shurikens = shurikens + 1
                end
            end

            assert(shurikens == 1, string.format('The pool has %d Koga Shuriken', shurikens))
            assert(count >= 3 and count <= 8, string.format('The pool has %d items', count))
        end)

        it('gives an appraisable dagger or box to whoever opens the second lockbox', function()
            instance:setLocalVar('gekkoDefeated', 1)
            instance:complete()

            player.entities:gotoAndTrigger(GetNPCByID(ID.npc.GEKKO_LOCKBOX, instance))

            local item = player:findItem(xi.item.UNAPPRAISED_DAGGER) or player:findItem(xi.item.UNAPPRAISED_BOX)
            assert(item, 'Nothing was handed out')
            assert(item:getAppraisalID() == xi.appraisal.origin.SCOUTING_THE_ASHU_TALIF, 'The item has the wrong origin')
            assert(xi.appraisal.appraisalItems[item:getID()][item:getAppraisalID()], 'The item cannot be appraised')
        end)

        it('completes the quest and lets players leave by the lifeboat', function()
            instance:setProgress(108)
            for _ = 1, 14 do
                xi.test.world:skipTime(1)
            end

            assert(instance:completed(), 'The instance did not complete')
            player.assert:hasCompletedQuest(questLog, questId)

            player.entities:gotoAndTrigger(GetNPCByID(ID.npc.LIFEBOAT_GATE, instance), { eventId = 3, finishOption = 1 })
            player.events:expect({ eventId = 102 })
            player.assert:inZone(xi.zone.ARRAPAGO_REEF)
            assert(xi.quest.getVar(player, questLog, questId, 'Prog') == 1, 'The mission is still active after leaving')
        end)

        it('takes the quest away when the mission fails', function()
            instance:fail()
            player.events:expect({ eventId = 102 })
            player.assert:inZone(xi.zone.ARRAPAGO_REEF)
            player.assert.no:hasQuest(questLog, questId)
        end)
    end)
end)
