local figure = world:find("figure")
local statue = world:find("statue")
local HAND = v3(0.1, 1.25, -0.55)
local MIDDLE = v3(0, 0.95, 0)
local PLACE = v3(1.6, 0, 0)

store.played, store.rounds, store.shown = {}, 0, ""

local function play(name: string, options)
    store.played[name] = true
    store.shown = name
    return fx:play(name, options)
end

local function for_a_while(name: string, seconds: number, options)
    local id = play(name, options)
    wait(seconds)
    fx:stop(id)
end

local SLASHES = {
    { "slash_sword", v3(0, 1.15, 0), 22 },
    { "slash_sword", v3(0, 1.15, 0), 158 },
    { "slash_heavy", v3(0, 1.2, 0), -35 },
    { "slash_dagger", v3(0, 1.2, 0), 40 },
    { "slash_spear", v3(0, 1.2, -0.3), 0 },
    { "slash_staff", v3(0, 1.0, 0), 4 },
    { "slash_claws", v3(0, 1.3, 0), -60 },
}
local function slashes()
    for _, slash in SLASHES do
        play(slash[1], { follow = figure, pos = slash[2], rot = { 0, 0, slash[3] } })
        wait(0.8)
    end
end

local function blows()
    for _, surface in { "stone", "wood", "metal", "flesh" } do
        local block = world:find(surface)
        play(`strike_{surface}`, { pos = block.pos + v3(0, 1.1, 0.35), normal = v3(0, 0.25, 1) })
        wait(0.6)
    end
    play("strike", { pos = PLACE + v3(0, 1.2, 0), normal = v3(0, 0.3, 1) })
    wait(0.9)
end

local function spell(kind: string)
    play(`{kind}_cast`, { follow = figure, pos = HAND, rot = { 0, -90, 0 } })
    wait(0.5)
    local from, to = figure.pos + v3(0.6, 1.25, 0), v3(2.6, 0.05, 0)
    local bolt, flown = play(`{kind}_bolt`, { pos = from, normal = to - from }), 0
    while flown < 0.42 do
        wait(0)
        flown += time.dt
        fx:move(bolt, from + (to - from) * math.min(flown / 0.42, 1))
    end
    fx:stop(bolt)
    play(`{kind}_burst`, { pos = to })
    wait(1.8)
end
local function spells()
    for _, kind in { "fire", "ice", "lightning", "poison", "light" } do
        spell(kind)
    end
    play("acid_spot", { pos = PLACE })
    wait(1.2)
end

local function on_the_figure()
    for_a_while("charge", 1, { follow = figure, pos = HAND })
    play("power_up", { follow = figure, pos = HAND })
    wait(1.4)
    for_a_while("aura", 2.2, { follow = figure })
    play("heal", { follow = figure })
    wait(1.4)
    for_a_while("magic", 1.6, { follow = figure })
    local dome = play("shield", { follow = figure, pos = MIDDLE })
    wait(1.2)
    play("shield_hit", { pos = figure.pos + v3(1.2, 1.2, 0.3), normal = v3(1, 0.2, 0.3) })
    wait(0.6)
    fx:stop(dome)
    play("shield_break", { follow = figure, pos = MIDDLE })
    wait(1.2)
end

local function on_the_ground()
    play("shockwave", { pos = PLACE })
    wait(1.4)
    play("heal_circle", { pos = PLACE })
    wait(2.8)
    play("summon", { pos = PLACE })
    wait(2.8)
    for_a_while("portal", 2.6, { pos = PLACE + v3(0, 1.25, 0), normal = v3(-0.4, 0, 1) })
end

local function coming_and_going()
    play("blink_out", { pos = figure.pos })
    wait(0.12)
    figure.visible = false
    wait(1)
    play("blink_in", { pos = figure.pos })
    wait(0.1)
    figure.visible = true
    wait(1)
    play("teleport", { pos = PLACE })
    wait(1.4)
    play("burn_away", { follow = statue })
    wait(1.6)
    statue.visible = false
    wait(0.8)
    statue.visible = true
    play("dissolve", { follow = statue })
    wait(1.2)
    statue.visible = false
    wait(0.8)
    statue.visible = true
end

function start()
    world.fade = 1
    go(function()
        wait(0.5)
        while true do
            for _, part in { slashes, blows, spells, on_the_figure, on_the_ground, coming_and_going } do
                part()
            end
            store.shown = ""
            store.rounds += 1
            wait(6)
        end
    end)
end

function draw()
    ui:text(60, 90, store.shown, { size = 34 })
end
