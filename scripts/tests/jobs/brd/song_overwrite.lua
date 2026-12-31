describe('Bard song overwriting', function()
    ---@type CClientEntityPair
    local bard

    before_each(function()
        bard = xi.test.world:spawnPlayer(
            {
                zone  = xi.zone.GM_HOME,
                job   = xi.job.BRD,
                level = 75,
            })

        -- Singing without an instrument allows one song.
        bard:setMod(xi.mod.MAXIMUM_SONGS_BONUS, 1)

        bard:addBardSong(bard, xi.effect.MADRIGAL, 10, 0, 60, bard:getID(), 0, 1)
        bard:addBardSong(bard, xi.effect.BALLAD, 1, 0, 120, bard:getID(), 0, 1)

        bard.assert:hasEffect(xi.effect.MADRIGAL)
        bard.assert:hasEffect(xi.effect.BALLAD)
    end)

    it('keeps the other song when an active song is recast', function()
        bard:addBardSong(bard, xi.effect.BALLAD, 1, 0, 120, bard:getID(), 0, 1)

        bard.assert:hasEffect(xi.effect.MADRIGAL)
        bard.assert:hasEffect(xi.effect.BALLAD)
    end)

    it('keeps the other song when an active song is recast with a lower song limit', function()
        bard:setMod(xi.mod.MAXIMUM_SONGS_BONUS, 0)
        bard:addBardSong(bard, xi.effect.BALLAD, 1, 0, 120, bard:getID(), 0, 1)

        bard.assert:hasEffect(xi.effect.MADRIGAL)
        bard.assert:hasEffect(xi.effect.BALLAD)
    end)

    it('replaces the song with the least time left when a new song goes over the limit', function()
        bard:addBardSong(bard, xi.effect.MINUET, 10, 0, 120, bard:getID(), 0, 1)

        bard.assert.no:hasEffect(xi.effect.MADRIGAL)
        bard.assert:hasEffect(xi.effect.BALLAD)
        bard.assert:hasEffect(xi.effect.MINUET)
    end)
end)
