-----------------------------------
-- Area: The Ashu Talif
--  NPC: Gate: Lifeboat
-- !pos 15.824 -22.747 -1.999 60
-----------------------------------
---@type TNpcEntity
local entity = {}

entity.onTrigger = function(player, npc)
    player:startEvent(3)
end

return entity
