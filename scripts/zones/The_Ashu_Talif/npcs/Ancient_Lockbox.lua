-----------------------------------
-- Area: The Ashu Talif
--  NPC: Ancient Lockbox (Scouting the Ashu Talif)
-----------------------------------
local ID = zones[xi.zone.THE_ASHU_TALIF]
-----------------------------------
---@type TNpcEntity
local entity = {}

local loot =
{
    {
        { itemId = xi.item.GOLD_BEASTCOIN,      weight = 120 },
        { itemId = xi.item.MYTHRIL_BEASTCOIN,   weight = 120 },
        { itemId = xi.item.PLATINUM_BEASTCOIN,  weight =  76 },
        { itemId = xi.item.JADEITE,             weight =  33 },
        { itemId = xi.item.EMERALD,             weight =  33 },
        { itemId = xi.item.RUBY,                weight =  33 },
        { itemId = xi.item.PERIDOT,             weight =  33 },
        { itemId = xi.item.TOPAZ,               weight =  33 },
        { itemId = xi.item.GARNET,              weight =  33 },
        { itemId = xi.item.AQUAMARINE,          weight =  33 },
        { itemId = xi.item.PEARL,               weight =  33 },
        { itemId = xi.item.BLACK_PEARL,         weight =  33 },
        { itemId = xi.item.SAPPHIRE,            weight =  33 },
        { itemId = xi.item.STAR_SAPPHIRE,       weight =  33 },
        { itemId = xi.item.TURQUOISE,           weight =  33 },
        { itemId = xi.item.MOONSTONE,           weight =  33 },
        { itemId = xi.item.SUNSTONE,            weight =  33 },
        { itemId = xi.item.SPINEL,              weight =  33 },
        { itemId = xi.item.ZIRCON,              weight =  33 },
        { itemId = xi.item.GOSHENITE,           weight =  33 },
        { itemId = xi.item.AMETRINE,            weight =  33 },
        { itemId = xi.item.DEATHSTONE,          weight =  33 },
        { itemId = xi.item.ANGELSTONE,          weight =  33 },
        { itemId = xi.item.SPHENE,              weight =  33 },
    },
}

entity.onTrigger = function(player, npc)
    local instance = player:getInstance()
    if
        not instance or
        not instance:completed() or
        npc:getLocalVar('open') == 1
    then
        return
    end

    if npc:getID() == ID.npc.GEKKO_LOCKBOX then
        local itemId = npc:getLocalVar('itemId')
        if itemId == 0 then
            itemId = math.randomInt(1, 100) <= 50 and xi.item.UNAPPRAISED_DAGGER or xi.item.UNAPPRAISED_BOX
            npc:setLocalVar('itemId', itemId)
        end

        if player:getFreeSlotsCount() == 0 then
            player:messageSpecial(ID.text.ITEM_CANNOT_BE_OBTAINED, itemId)
            return
        end

        player:addItem({ id = itemId, appraisal = xi.appraisal.origin.SCOUTING_THE_ASHU_TALIF })

        for _, member in pairs(instance:getChars()) do
            member:messageName(ID.text.PLAYER_OBTAINS_ITEM, player, itemId)
        end
    else
        for _ = 1, math.randomInt(2, 7) do
            player:addTreasure(utils.selectFromLootGroups(player, loot)[1].itemId, npc)
        end

        player:addTreasure(xi.item.KOGA_SHURIKEN, npc)
    end

    npc:setLocalVar('open', 1)
    npc:setUntargetable(true)
    npc:entityAnimationPacket(xi.animationString.OPEN_CRATE_GLOW)

    npc:timer(3000, function(npcArg)
        npcArg:entityAnimationPacket(xi.animationString.STATUS_DISAPPEAR)
    end)

    npc:timer(5000, function(npcArg)
        npcArg:setStatus(xi.status.DISAPPEAR)
    end)
end

return entity
