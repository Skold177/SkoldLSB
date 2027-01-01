-----------------------------------
-- Zone: The_Ashu_Talif (60)
-----------------------------------
---@type TZone
local zoneObject = {}

zoneObject.onInitialize = function(zone)
end

zoneObject.onInstanceZoneIn = function(player, instance)
    if player:getInstance() == nil then
        player:setPos(0, 0, 0, 0, 54)
        return
    end

    local pos = player:getPos()
    if pos.x == 0 and pos.y == 0 and pos.z == 0 then
        local entrypos = instance:getEntryPos()
        player:setPos(entrypos.x, entrypos.y, entrypos.z, entrypos.rot)
    end

    player:addTempItem(5349)
end

zoneObject.onTriggerAreaEnter = function(player, triggerArea)
end

zoneObject.onEventUpdate = function(player, csid, option, npc)
end

zoneObject.onEventFinish = function(player, csid, option, npc)
    if csid == 3 and option == 1 then
        npc:openDoor()
        player:startEvent(102)
    elseif csid == 102 then
        local instance = player:getInstance()
        if instance and instance:getName() == 'scouting_the_ashu_talif' then
            player:setPos(-444.06, -4.12, -413.93, 126, xi.zone.ARRAPAGO_REEF)
        else
            player:setPos(0, 0, 0, 0, xi.zone.ARRAPAGO_REEF)
        end
    end
end

zoneObject.onInstanceLoadFailed = function()
    return xi.zone.ARRAPAGO_REEF
end

return zoneObject
