local body = require("@duel/body")
local core = require("@duel/core")
local keys = require("@duel/keys")
local M = {}

function M.new(level)
    return {
        level = level, queue = {}, at = 1, wait = 30, walk = 0, left = 0, saw = "", guard = 0, low = false, next = 0,
    }
end

local function type_in(b, f, m, law)
    b.queue, b.at = keys.typed(m.inputs[1], f.face, law.charge), 1
end
local function busy(b) return b.at <= #b.queue end

local function choose(fight, f, gap, wanted)
    local list, all = {}, 0
    for _, m in fight.who[f.side].list do
        if #m.inputs == 0 or #m.after > 0 or m.cost > f.meter then continue end
        local w = wanted(m, m.reach - gap)
        if w > 0 then
            table.insert(list, { m, w })
            all += w
        end
    end
    local x = core.random(fight.s) * all
    for _, e in list do
        x -= e[2]
        if x <= 0 then return e[1] end
    end
    return nil
end

local function follow(fight, f, m, gap)
    local best, value = nil, 0
    for _, o in fight.who[f.side].list do
        if #o.inputs == 0 or o.cost > f.meter or o.level == "throw" then continue end
        local ok = if #o.after > 0 then table.find(o.after, m.name)
            else table.find(m.cancel, o.kind) or table.find(m.cancel, o.name)
        if not ok or o.reach < gap + 0.05 or (f.y > 0) ~= (o.from == "air") then continue end
        if o.startup + 1 > m.stun + 2 then continue end
        local v = o.damage * o.hits + (if o.cost > 0 then 60 else 0) + core.random(fight.s) * 30
        if v > value then
            best, value = o, v
        end
    end
    return best
end

local function strikes(act) return act == "move" end

local function answer(fight, b, f, foe, l, gap)
    local s, law = fight.s, fight.law
    if strikes(foe.act) and not foe.halted and foe.t == l.react then
        local m = fight.who[foe.side].list[foe.move]
        if m.level ~= "throw" and foe.t <= m.last and core.random(s) < l.block then
            b.guard, b.low = m.last - foe.t + 14, m.level == "low" or (m.level ~= "over" and core.random(s) < 0.5)
            return true
        end
    end
    for _, p in s.shots do
        if p.by == foe.side and b.guard <= 0 and math.abs(p.x - f.x) < 1.6 and (f.x - p.x) * p.face > 0 then
            if core.random(s) < l.block * 0.12 then b.guard, b.low = 24, false end
        end
    end
    if foe.act == "air" and foe.vy < 0 and foe.y > 0.5 and gap < 1.5 and b.saw ~= "air" then
        b.saw = "air"
        if core.random(s) < l.air then
            local m = choose(fight, f, gap, function(m, over)
                if m.from == "air" or m.shot or m.level == "throw" then return 0 end
                return if m.safe and m.leap then 6 elseif m.box[1] and m.box[1][4] > 1.8 and over > -0.5 then 3 else 0
            end)
            if m then
                type_in(b, f, m, law)
                return true
            end
            b.guard, b.low = 26, false
            return true
        end
    elseif foe.act ~= "air" then
        b.saw = foe.act
    end
    if strikes(foe.act) and not foe.halted then
        local m = fight.who[foe.side].list[foe.move]
        local rest = m.total - foe.t
        if foe.t == m.last + 1 + l.react // 3 and core.random(s) < l.punish then
            local hit = choose(fight, f, gap, function(o, over)
                if o.from == "air" or o.shot or o.level == "throw" or over < 0.05 then return 0 end
                return if o.startup + 1 + o.long * 2 < rest then o.damage else 0
            end)
            if hit then
                type_in(b, f, hit, law)
                return true
            end
        end
    end
    return false
end

local function roam(fight, b, f, foe, l, gap)
    local s, law = fight.s, fight.law
    b.wait -= 1
    if b.wait > 0 then return end
    b.wait = math.floor(l.wait * (0.5 + core.random(s)))
    local r = core.random(s)
    if foe.act == "down" or foe.act == "rise" then
        b.walk, b.left = if gap > 0.9 then 1 else 0, 10
        return
    end
    if r < l.throw and gap < 1.05 and foe.y <= 0 then
        local m = choose(fight, f, gap, function(m) return if m.level == "throw" and m.from ~= "air" then 1 else 0 end)
        if m then return type_in(b, f, m, law) end
    end
    if r < l.throw + l.jump and gap > 1.6 and gap < 3.4 then
        b.queue, b.at = {}, 1
        for _ = 1, 6 do
            table.insert(b.queue, keys.pack(f.face, 1, nil))
        end
        b.next = 1
        return
    end
    if core.random(s) < l.attack then
        local m = choose(fight, f, gap, function(m, over)
            if m.from == "air" or m.level == "throw" or foe.y > 0.4 then return 0 end
            if m.shot then return if gap > 2.6 then 3 elseif gap > 1.8 then 0.6 else 0 end
            if over < 0.02 then return 0 end
            if m.cost > 0 then return 0.25 end
            if m.leap then return 0.1 end
            return if m.kind == "special" then 0.7 elseif m.on_block < -8 then 0.5 else 2
        end)
        if m then return type_in(b, f, m, law) end
    end
    local near = core.random(s)
    if gap > 2.2 then
        if near < 0.2 and gap > 3 then
            b.queue, b.at = {}, 1
            for _, x in { f.face, f.face, 0, 0, f.face, f.face } do
                table.insert(b.queue, keys.pack(x, 0, nil))
            end
            return
        end
        b.walk, b.left = if near < 0.8 then 1 else -1, 8 + near * 22 // 1
    else
        b.walk, b.left = if near < 0.45 then 1 elseif near < 0.8 then -1 else 0, 6 + near * 16 // 1
    end
end

function M.think(fight, side, b)
    local s = fight.s
    local f, foe = s[side], s[3 - side]
    local l = fight.law.level[b.level]
    if s.phase ~= "fight" then
        b.queue, b.at, b.guard, b.left, b.wait = {}, 1, 0, 0, 10
        return keys.NONE
    end
    if s.freeze > 0 then return keys.NONE end
    local gap = math.abs(f.x - foe.x) - fight.who[foe.side].body.width * 0.4
    if f.act == "move" and f.contact ~= "" and f.since == 1 and not f.halted and not busy(b) then
        local m = fight.who[side].list[f.move]
        if core.random(s) < (if f.contact == "hit" then l.combo else l.combo * 0.3) then
            local o = follow(fight, f, m, gap)
            if o then type_in(b, f, o, fight.law) end
        end
    end
    if busy(b) then
        local code = b.queue[b.at]
        b.at += 1
        return code
    end
    if f.act == "hold" and f.t == 5 and core.random(s) < l.block * 0.5 then
        return keys.pack(0, 0, { throw = true })
    end
    if f.act == "air" then
        if b.next == 1 and f.vy < 0 and f.y < 1.3 and gap < 1.6 then
            b.next = 0
            local m = choose(fight, f, 0, function(m) return if m.from == "air" and not m.shot then m.damage else 0 end)
            if m then type_in(b, f, m, fight.law) end
        end
        return keys.NONE
    end
    if f.act == "block" and b.guard <= 0 then b.guard = 10 end
    if not answer(fight, b, f, foe, l, gap) and b.guard <= 0 and body.free(f) then roam(fight, b, f, foe, l, gap) end
    if b.guard > 0 then
        b.guard -= 1
        local away = if foe.x > f.x then -1 else 1
        if f.act == "block" and strikes(foe.act) then
            local level = fight.who[foe.side].list[foe.move].level
            if level == "low" or level == "over" then b.low = level == "low" end
        end
        return keys.pack(away, if b.low then -1 else 0, nil)
    end
    if b.left > 0 then
        b.left -= 1
        return keys.pack(b.walk * f.face, 0, nil)
    end
    return keys.NONE
end
return M
