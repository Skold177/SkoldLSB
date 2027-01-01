-----------------------------------
-- Scouting the Ashu Talif
-----------------------------------
-- !addquest 6 101
-- Halshaob       : !pos 28.537 -6.000 -85.250 53
-- Cutter         : !pos -462 -2 -394 54
-- Gate: Lifeboat : !pos 15.824 -22.747 -1.999 60
-----------------------------------

local quest = Quest:new(xi.questLog.AHT_URHGAN, xi.quest.id.ahtUrhgan.SCOUTING_THE_ASHU_TALIF)

quest.sections =
{
    {
        check = function(player, status, vars)
            return vars.Prog == 0 and
                player:hasCompletedMission(xi.mission.log_id.TOAU, xi.mission.id.toau.GUESTS_OF_THE_EMPIRE)
        end,

        [xi.zone.NASHMAU] =
        {
            ['Halshaob'] = quest:progressEvent(300),

            onEventFinish =
            {
                [300] = function(player, csid, option, npc)
                    quest:setVar(player, 'Prog', 1)
                end,
            },
        },
    },

    {
        check = function(player, status, vars)
            return vars.Prog >= 1
        end,

        [xi.zone.NASHMAU] =
        {
            ['Halshaob'] =
            {
                onTrade = function(player, npc, trade)
                    if
                        quest:getVar(player, 'Prog') == 1 and
                        quest:getVar(player, 'Wait') == 0 and
                        npcUtil.tradeMatches(trade, { { xi.item.IMPERIAL_BRONZE_PIECE, 3 } })
                    then
                        return quest:progressEvent(302, xi.item.IMPERIAL_BRONZE_PIECE, 3, quest.questId)
                    end
                end,

                onTrigger = function(player, npc)
                    local hiddenMissions = player:hasCompletedQuest(quest.areaId, quest.questId) and 4088 or 4092
                    local activeMission  = quest:getVar(player, 'Prog') == 2 and 2 or 0

                    return quest:event(301, hiddenMissions, 0, 0, activeMission, quest:getVar(player, 'Wait'))
                end,
            },

            onEventFinish =
            {
                [302] = function(player, csid, option, npc)
                    player:tradeComplete()
                    quest:begin(player)
                    quest:setVar(player, 'Prog', 2)
                    quest:setTimedVar(player, 'Wait', JstMidnight())
                end,
            },
        },

        [xi.zone.THE_ASHU_TALIF] =
        {
            onZoneOut = function(player)
                if quest:getVar(player, 'Prog') == 3 then
                    player:delCurrentQuest(quest.areaId, quest.questId)
                    quest:setVar(player, 'Prog', 1)
                end
            end,
        },
    },
}

return quest
