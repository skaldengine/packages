-- scene: demo
-- time: 150
local most, done = 0, nil

return function()
    most = math.max(most, fx:count())
    if store.rounds > 0 then
        done = done or time.now
        for _, name in folder("effects") do
            if not store.played[name] then
                fail(`{name} is not in the demo`)
            end
        end
        if most < 200 then
            fail(`only {most} particles were alive at once`)
        end
        if fx:count() == 0 then
            pass(`{#folder("effects")} effects, up to {most} particles at once, and all of them come to an end`)
        elseif time.now > done + 5.5 then
            fail(`{fx:count()} particles are still there after everything was stopped`)
        end
    end
    return {}
end
