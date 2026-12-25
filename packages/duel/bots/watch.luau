-- scene: demo
-- time: 300
local duel = require("@duel")
local moved = { 0, 0 }
local last = { nil, nil }

store.next = "watch"
return function()
    local game = duel.now
    if store.wish ~= "watch" or not game then return nil end
    local s = game.s
    for i = 1, 2 do
        local f = s[i]
        if f.x ~= f.x or math.abs(f.x) > game.law.width / 2 or f.y < 0 or f.y > 6 then
            fail(`fighter {i} is at {f.x}, {f.y}`)
        end
        if last[i] then moved[i] += math.abs(f.x - last[i]) end
        last[i] = f.x
        local figure = world:find(`duel_{i}`)
        if math.abs(figure.pos.x - f.x) > 0.6 then
            fail(`the figure of fighter {i} is at {figure.pos.x}, the fighter itself at {f.x}`)
        end
        if figure.mirrored ~= (f.face < 0) then fail(`fighter {i} looks the wrong way`) end
    end
    if store.result then
        local seen = store.events
        for _, kind in { "move", "hit", "block", "jump", "land", "round", "over" } do
            if not seen[kind] then fail(`a whole duel went by without '{kind}'`) end
        end
        if moved[1] < 5 or moved[2] < 5 then fail(`they hardly moved: {moved[1]} m and {moved[2]} m`) end
        local kinds = 0
        for _ in store.moves do
            kinds += 1
        end
        if kinds < 10 then fail(`only {kinds} different moves in a whole duel`) end
        pass(`fighter {store.result} wins, {seen.hit} hits, {seen.block} blocks, {kinds} different moves`)
    end
    return nil
end
