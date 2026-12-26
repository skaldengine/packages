local body = require("@duel/body")
local glyphs = require("@skald/glyphs")
local keys = require("@duel/keys")
local strike = require("@duel/strike")
local X = {}
X.colors = {
    hurt = { 0.25, 0.85, 0.40, 0.9 }, hit = { 1, 0.20, 0.14, 1 }, soon = { 1, 0.75, 0.15, 0.9 },
    push = { 0.8, 0.8, 0.8, 0.35 },
    throw = { 0.75, 0.35, 1, 1 }, safe = { 0.55, 0.80, 1, 0.9 },
}
X.short = { light = "L", medium = "M", heavy = "H", special = "S", throw = "T" }
local LINES = 14

function X.new(fight)
    return { fight = fight, list = { {}, {} }, held = { -1, -1 }, last = { false, false }, shown = 1 }
end
function X.hear(x, c1, c2)
    for i, code in { c1, c2 } do
        local list = x.list[i]
        if code ~= x.held[i] then
            local fresh = 0
            local before = if x.held[i] < 0 then 0 else keys.mask(x.held[i])
            for n = 1, #keys.BUTTONS do
                if keys.has(keys.mask(code), n) and not keys.has(before, n) then fresh += 2 ^ (n - 1) end
            end
            x.held[i] = code
            table.insert(list, 1, { dir = keys.dir(code), mask = fresh, n = 0 })
            if #list > LINES then table.remove(list) end
        end
        list[1].n = math.min(list[1].n + 1, 99)
    end
    for i = 1, 2 do
        local f = x.fight.s[i]
        if f.act == "move" and f.t == 1 then
            x.last[i] = f.move
            x.shown = i
        end
    end
end

local function box(show, f, b, color, fill)
    local l, lo, r, hi = strike.placed(b, f.x, f.y, f.face)
    local x1, y1, ok = ui:project(show:place(l, hi))
    local x2, y2, too = ui:project(show:place(r, lo))
    if not (ok or too) then return end
    local x, w = math.min(x1, x2), math.abs(x2 - x1)
    if fill then ui:rect(x, y1, w, y2 - y1, { color[1], color[2], color[3], 0.24 }) end
    ui:frame(x, y1, w, y2 - y1, 2.5, color)
end
function X.boxes(x, show)
    local fight, c = x.fight, X.colors
    for i = 1, 2 do
        local f, who = fight.s[i], fight.who[i]
        local m = body.move(f, who)
        local half, tall = who.body.width / 2, body.tall(f, who)
        box(show, f, { -half, 0, half, math.max(tall, 0.05) }, c.push)
        local safe = f.safe > 0 or (m and m.safe and f.t >= m.safe[1] and f.t <= m.safe[2])
        for _, b in body.hurt(f, who) do
            box(show, f, b, if safe then c.safe else c.hurt, true)
        end
        if m and f.act == "move" and f.t <= m.last then
            local open = false
            for _, w in m.windows do
                if f.t >= w[1] and f.t <= w[2] then open = true end
            end
            for _, b in m.box do
                box(show, f, b, if not open then c.soon elseif m.level == "throw" then c.throw else c.hit, open)
            end
        end
    end
    for _, p in fight.s.shots do
        for _, b in fight.who[p.by].list[p.move].shot.box do
            box(show, p, b, c.hit, true)
        end
    end
end

local WHITE, DIM = { 1, 1, 1, 0.95 }, { 1, 1, 1, 0.6 }
local function line(x, y, t, size, align, color)
    ui:text(x, y, t, { size = size, align = align or 0, color = color or WHITE, shadow = 0.8, weight = 0.06 })
end
local function plus(n) return if type(n) == "number" then (if n > 0 then `+{n}` else tostring(n)) else n end
function X.data(x)
    local fight, i = x.fight, x.shown
    local n = x.last[i]
    local m = n and fight.who[i].list[n]
    if not m then return end
    local f, mid = fight.s[i], ui.width / 2
    local at = if f.act == "move" and f.move == n then f.t else 0
    local one = math.min(11, 760 / m.total)
    local x0, y0 = mid - one * m.total / 2, 884
    for t = 1, m.total do
        local c = X.colors.soon
        if t > m.startup then c = { 0.25, 0.50, 1, 0.9 } end
        for _, w in m.windows do
            if t >= w[1] and t <= w[2] then c = X.colors.hit end
        end
        ui:rect(x0 + (t - 1) * one, y0, one - 1.5, 20, if at > 0 and t > at then { c[1], c[2], c[3], 0.35 } else c, 2)
    end
    local air = m.from == "air"
    local on_hit = if m.launch or m.level == "throw" then "down" elseif air then "–" else plus(m.on_hit)
    local on_block = if m.level == "throw" or air then "–" else plus(m.on_block)
    line(mid, y0 - 14, `{m.title}   {m.shown}`, 24, 0.5)
    local parts = `startup {m.startup}   active {m.active}` .. (if m.hits > 1 then ` x {m.hits}` else "")
        .. `   recovery {m.recovery}   damage {m.damage}   {m.level}   hit {on_hit}   block {on_block}`
    line(mid, y0 + 46, parts, 21, 0.5, DIM)
    local s = fight.s
    if s.lead_by >= 0 then
        local who = if s.lead_by == 0 then "even" else plus(if s.lead_by == i then s.lead else -s.lead)
        line(mid, y0 - 46, `measured {who}`, 21, 0.5, X.colors.soon)
    end
end
function X.inputs(x, i)
    local px = if i == 1 then 74 else ui.width - 190
    for n, e in x.list[i] do
        local y, a = 430 + n * 32, 1 - n / (LINES + 4)
        line(px, y + 7, tostring(e.n), 18, 1, { 1, 1, 1, 0.5 * a })
        local dx, dy = keys.col(e.dir), keys.row(e.dir)
        if dx ~= 0 or dy ~= 0 then
            local k = if dx ~= 0 and dy ~= 0 then 0.7071 else 1
            glyphs.arrow(px + 26, y, dx * k, -dy * k, 9, { 1, 1, 1, a })
        end
        local at = px + 48
        for b, name in keys.BUTTONS do
            if keys.has(e.mask, b) then
                line(at, y + 7, X.short[name], 20, 0, { X.colors.soon[1], X.colors.soon[2], X.colors.soon[3], a })
                at += 22
            end
        end
    end
end
return X
