-- scene: start
-- time: 90
local all, at, wait, most = folder("effects"), 0, 0, 0
return function(dt)
    if #all ~= 44 then fail(`the game sees {#all} effects of the package`) end
    most = math.max(most, fx:count())
    wait -= dt
    if wait <= 0 then
        at += 1
        wait = 0.5
        if at > #all then
            if most < 200 then fail(`only {most} particles were alive at once`) end
            pass(`{#all} effects of the package played in the scene of the game, up to {most} particles at once`)
            return {}
        end
        fx:play(all[at], { pos = world:find("hero").pos + v3(0, 1, -3) })
    end
    return {}
end
