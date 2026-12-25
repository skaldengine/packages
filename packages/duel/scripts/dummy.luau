local body = require("@duel/body")
local keys = require("@duel/keys")
local mind = require("@duel/mind")
local D = {}
D.STANCES = { "stand", "crouch", "jump", "block", "after", "throw", "play", "mind" }
D.TITLES = {
    stand = "Stands", crouch = "Crouches", jump = "Jumps", block = "Blocks everything", after = "Blocks after a hit",
    throw = "Escapes throws", play = "Repeats the recording", mind = "Fights",
}
local MOST = 600

function D.new(level) return { stance = "stand", tape = {}, at = 1, mode = "", mind = mind.new(level or "normal") } end

function D.record(d)
    if d.mode == "record" then
        d.mode, d.stance, d.at = "", "play", 1
    else
        d.mode, d.tape = "record", {}
    end
end
function D.take(d, code)
    if #d.tape >= MOST then return D.record(d) end
    table.insert(d.tape, code)
end

local function guard(fight, f, foe)
    local away = if foe.x > f.x then -1 else 1
    local low = false
    if foe.act == "move" then low = fight.who[foe.side].list[foe.move].level == "low" end
    for _, p in fight.s.shots do
        if p.by == foe.side then low = false end
    end
    return keys.pack(away, if low then -1 else 0, nil)
end
function D.think(fight, side, d)
    local s = fight.s
    local f, foe = s[side], s[3 - side]
    if d.stance == "mind" then return mind.think(fight, side, d.mind) end
    if d.stance == "crouch" then return keys.pack(0, -1, nil) end
    if d.stance == "jump" then return keys.pack(0, if body.free(f) and s.step - f.free > 20 then 1 else 0, nil) end
    if d.stance == "block" then
        local due = foe.act == "move" or #s.shots > 0 or f.act == "block"
        return if due then guard(fight, f, foe) else keys.NONE
    end
    if d.stance == "after" then
        local fresh = body.free(f) and f.free > 0 and s.step - f.free < 40
        return if fresh or f.act == "block" or f.act == "hurt" then guard(fight, f, foe) else keys.NONE
    end
    if d.stance == "throw" then
        return if f.act == "hold" and f.t == 3 then keys.pack(0, 0, { throw = true }) else keys.NONE
    end
    if d.stance == "play" and #d.tape > 0 then
        local code = d.tape[d.at]
        d.at = d.at % #d.tape + 1
        return code
    end
    return keys.NONE
end
return D
