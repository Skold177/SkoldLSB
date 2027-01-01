-----------------------------------
-- Scouting the Ashu Talif
-- !instance 60 scouting_the_ashu_talif
-----------------------------------
local ID = zones[xi.zone.THE_ASHU_TALIF]
-----------------------------------
local instanceObject = {}

local crew = ID.mob.SCOUTING_CREW_OFFSET
local imp  = ID.mob.WATCH_IMP_OFFSET

local waves =
{
    [1]  = { total = 3,   mobs = { crew + 6, crew + 10, crew + 14 } },
    [2]  = { total = 8,   mobs = { crew, crew + 4, crew + 8, crew + 9, crew + 13 } },
    [3]  = { total = 28,  mobs = { crew, crew + 2, crew + 4, crew + 5, crew + 8, crew + 9, crew + 11, crew + 13 }, gekko = true, waitForGekko = true },
    [4]  = { total = 29,  mobs = { imp } },
    [5]  = { total = 31,  mobs = { imp + 1, imp + 2 } },
    [6]  = { total = 35,  mobs = { imp, imp + 1, imp + 2, imp + 3 }, gekko = true, waitForGekko = true },
    [7]  = { total = 43,  mobs = { crew, crew + 4, crew + 8, imp } },
    [8]  = { total = 71,  mobs = { crew, crew + 4, crew + 8, crew + 9, crew + 13, imp, imp + 1 }, gekko = true, waitForGekko = true },
    [9]  = { total = 87,  mobs = { crew, crew + 4, crew + 8, crew + 9, crew + 13, crew + 14, imp, imp + 1 }, gekko = true },
    [10] = { total = 90,  mobs = { imp, imp + 1, imp + 2 } },
    [11] = { total = 108, mobs = { crew, crew + 4, crew + 8, crew + 9, crew + 10, crew + 14, imp, imp + 1, imp + 2 } },
}

local supplies =
{
    xi.item.DAEDALUS_WING,
    xi.item.VILE_ELIXIR_P1,
    xi.item.REVITALIZER,
}

instanceObject.registryRequirements = function(player)
    return xi.quest.getVar(player, xi.questLog.AHT_URHGAN, xi.quest.id.ahtUrhgan.SCOUTING_THE_ASHU_TALIF, 'Prog') == 2
end

instanceObject.entryRequirements = function(player)
    return xi.quest.getVar(player, xi.questLog.AHT_URHGAN, xi.quest.id.ahtUrhgan.SCOUTING_THE_ASHU_TALIF, 'Prog') == 2
end

instanceObject.onInstanceCreated = function(instance)
    instance:setStage(0)
    instance:setProgress(0)
    instance:setLocalVar('waveTime', 60)

    local gate = GetNPCByID(ID.npc.LIFEBOAT_GATE, instance)
    if gate then
        gate:setUntargetable(true)
    end
end

instanceObject.onInstanceCreatedCallback = function(player, instance)
    xi.instance.onInstanceCreatedCallback(player, instance)
end

instanceObject.afterInstanceRegister = function(player)
    local instance = player:getInstance()

    xi.quest.setVar(player, xi.questLog.AHT_URHGAN, xi.quest.id.ahtUrhgan.SCOUTING_THE_ASHU_TALIF, 'Prog', 3)
    player:messageSpecial(ID.text.TIME_TO_COMPLETE, instance:getTimeLimit() / 60)
end

instanceObject.onInstanceTimeUpdate = function(instance, elapsed)
    xi.instance.updateInstanceTime(instance, elapsed, ID.text)

    if
        instance:failed() or
        instance:completed()
    then
        return
    end

    instance:setLocalVar('elapsed', elapsed)

    local completeTime = instance:getLocalVar('completeTime')
    if completeTime > 0 then
        if elapsed >= completeTime then
            instance:complete()
        end

        return
    end

    local players      = instance:getChars()
    local suppliesTime = instance:getLocalVar('suppliesTime')
    if
        suppliesTime > 0 and
        elapsed >= suppliesTime
    then
        instance:setLocalVar('suppliesTime', 0)

        for _, player in pairs(players) do
            for _, itemId in ipairs(supplies) do
                if not player:hasItem(itemId, xi.inv.TEMP_ITEMS) then
                    player:addTempItem(itemId)
                end
            end

            player:messageSpecial(ID.text.BAG_FEELS_HEAVIER)
        end
    end

    local gekko = GetMobByID(ID.mob.SWIFTWINGED_GEKKO, instance)
    if not gekko then
        return
    end

    local gekkoTime = instance:getLocalVar('gekkoTime')
    if
        gekkoTime > 0 and
        elapsed >= gekkoTime
    then
        gekkoTime = 0
        instance:setLocalVar('gekkoTime', 0)

        if
            instance:getLocalVar('gekkoDefeated') == 0 and
            not gekko:isSpawned()
        then
            SpawnMob(ID.mob.SWIFTWINGED_GEKKO, instance)
            gekko:hideName(true)
            gekko:setUntargetable(true)
            gekko:setLocalVar('engageTime', elapsed + 3)
        end
    end

    local stage          = instance:getStage()
    local spawned        = instance:getLocalVar('spawned')
    local waveTime       = instance:getLocalVar('waveTime')
    local isGekkoPresent = gekko:isSpawned() and gekko:isAlive()

    if
        instance:getLocalVar('waitForGekko') == 1 and
        gekkoTime == 0 and
        not isGekkoPresent
    then
        waveTime = elapsed + 11
        instance:setLocalVar('waitForGekko', 0)
    end

    if
        waveTime == 0 and
        instance:getLocalVar('waitForGekko') == 0 and
        stage < #waves and
        instance:getProgress() >= waves[stage].total
    then
        if waves[stage].gekko then
            instance:setLocalVar('gekkoTime', elapsed + 8)
        end

        if waves[stage].waitForGekko then
            instance:setLocalVar('waitForGekko', 1)
        else
            waveTime = elapsed + 11
        end
    end

    if waveTime > 0 then
        local isWaveFull = spawned >= waves[stage + 1].total

        if
            elapsed >= waveTime or
            (isWaveFull and elapsed >= waveTime - 3)
        then
            waveTime = 0
            stage    = stage + 1
            instance:setStage(stage)

            if not isWaveFull then
                for _, mobId in ipairs(waves[stage].mobs) do
                    instance:setLocalVar(string.format('opening%d', mobId), 1)
                end
            end
        end
    end

    instance:setLocalVar('waveTime', waveTime)

    if stage == 0 then
        return
    end

    local canSpawn = spawned < waves[stage].total
    for mobId = crew, imp + 3 do
        local mob         = GetMobByID(mobId, instance)
        local openingVar  = string.format('opening%d', mobId)
        local respawnVar  = string.format('respawn%d', mobId)
        local respawnTime = instance:getLocalVar(respawnVar)
        local isRespawn   = respawnTime > 0 and elapsed >= respawnTime

        if
            mob and
            (isRespawn or instance:getLocalVar(openingVar) == 1) and
            (not canSpawn or not mob:isSpawned())
        then
            instance:setLocalVar(openingVar, 0)

            if
                isRespawn or
                (canSpawn and mobId >= imp)
            then
                instance:setLocalVar(respawnVar, 0)
            end

            if canSpawn then
                spawned = spawned + 1
                SpawnMob(mobId, instance)

                if mobId < imp then
                    mob:hideName(true)
                    mob:setUntargetable(true)
                    mob:setLocalVar('engageTime', elapsed + 3)
                end
            end
        end
    end

    instance:setLocalVar('spawned', spawned)

    local idleMobs = {}
    local fighting = {}
    for mobId = crew, ID.mob.SWIFTWINGED_GEKKO do
        local mob = GetMobByID(mobId, instance)

        if
            mob and
            mob:isSpawned() and
            mob:isAlive()
        then
            if mob:isEngaged() then
                table.insert(fighting, mob)
            elseif elapsed >= mob:getLocalVar('engageTime') then
                if mob:getUntargetable() then
                    mob:hideName(false)
                    mob:setUntargetable(false)
                end

                local target   = nil
                local distance = 15

                for _, player in pairs(players) do
                    local playerDistance = mob:checkDistance(player)

                    if
                        player:isAlive() and
                        playerDistance <= distance
                    then
                        target   = player
                        distance = playerDistance
                    end
                end

                if target then
                    mob:updateEnmity(target)
                    table.insert(fighting, mob)
                else
                    table.insert(idleMobs, mob)
                end
            end
        end
    end

    for _, ally in ipairs(fighting) do
        local target = ally:getTarget()

        for index = #idleMobs, 1, -1 do
            local mob = idleMobs[index]

            if
                target and
                mob:checkDistance(ally) <= 15
            then
                mob:updateEnmity(target)
                table.insert(fighting, mob)
                table.remove(idleMobs, index)
            end
        end
    end
end

instanceObject.onInstanceProgressUpdate = function(instance, progress)
    local elapsed = instance:getLocalVar('elapsed')

    if
        progress == waves[6].total or
        progress == waves[8].total
    then
        instance:setLocalVar('suppliesTime', elapsed + 5)
    elseif progress == 57 then
        instance:setLocalVar('gekkoTime', elapsed)
    elseif progress == waves[#waves].total then
        instance:setLocalVar('completeTime', elapsed + 10)
    end
end

instanceObject.onInstanceFailure = function(instance)
    for _, player in pairs(instance:getChars()) do
        player:messageSpecial(ID.text.MISSION_FAILED, 10, 10)
        player:startEvent(102)
    end
end

instanceObject.onInstanceComplete = function(instance)
    local gate = GetNPCByID(ID.npc.LIFEBOAT_GATE, instance)
    if gate then
        gate:setUntargetable(false)
    end

    local lockbox = GetNPCByID(ID.npc.SCOUTING_LOCKBOX, instance)
    if lockbox then
        lockbox:setPos(0, -22, 18, 192)
        lockbox:setStatus(xi.status.NORMAL)
    end

    local gekkoLockbox = GetNPCByID(ID.npc.GEKKO_LOCKBOX, instance)
    if
        gekkoLockbox and
        instance:getLocalVar('gekkoDefeated') == 1
    then
        gekkoLockbox:setPos(-2, -22, 18, 192)
        gekkoLockbox:setStatus(xi.status.NORMAL)
    end

    for _, player in pairs(instance:getChars()) do
        if xi.quest.getVar(player, xi.questLog.AHT_URHGAN, xi.quest.id.ahtUrhgan.SCOUTING_THE_ASHU_TALIF, 'Prog') == 3 then
            npcUtil.completeQuest(player, xi.questLog.AHT_URHGAN, xi.quest.id.ahtUrhgan.SCOUTING_THE_ASHU_TALIF)
        end

        player:timer(2000, function(playerArg)
            playerArg:messageText(playerArg, ID.text.OBJECTIVE_COMPLETE, false)
        end)
    end
end

return instanceObject
