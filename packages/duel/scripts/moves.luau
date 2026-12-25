local fill = require("@skald/sheet").fill
local keys = require("@duel/keys")
local M = {}

local NONE_KEYS = { box = {}, limb = {}, body = {} }
local MOVE = {
    title = "", input = {}, from = "", kind = "normal", level = "", priority = 0, after = {},
    startup = 5, active = 2, recovery = 8, hits = 1, gap = 4,
    damage = 30, chip = 0, cost = 0, gain = -1, least = 0, scale = 1,
    on_hit = 2, on_block = -2, stun = 0, block_stun = 0, stop = -1, freeze = -1,
    push = 0.4, push_block = 0.5, launch = {}, wall = false, hard = false, juggle = 1, armour = 0,
    box = {}, limb = {}, body = {}, low = false,
    step = {}, safe = {}, safe_to = "all",
    cancel = {}, cancel_for = 12, cancel_on = "contact",
    clip = "", at = -1, sound = "", hit_sound = "", effect = "", hit_effect = "", shake = 0,
}
local PARTS = {
    grab = {
        steps = 40, at = 30, ["break"] = 8, gap = 0.75, up = 0, swap = false, clip = "", victim = "",
        launch = { 2.4, 3.4 },
    },
    shot = {
        speed = 6, from = { 0.7, 1.15 }, box = { -0.18, -0.18, 0.18, 0.18 }, life = 150, hits = 1, most = 1, model = "",
        scale = 1, spin = 0, trail = "", glow = 1,
    },
    leap = { at = 3, up = 6.5, side = 1, land = 12 },
}
local CHOICE = {
    from = { "", "ground", "stand", "crouch", "air" },
    kind = { "normal", "command", "special", "super", "throw" },
    level = { "", "high", "mid", "low", "over", "throw" },
    safe_to = { "all", "strike", "throw", "shot" },
    cancel_on = { "contact", "hit", "always" },
}
local function stop_for(damage) return math.clamp(math.floor(6 + damage / 16), 6, 14) end

function M.boxes(v, at, bad)
    if #v == 0 then return {} end
    local list = if type(v[1]) == "number" then { v } else v
    for _, b in list do
        local ok = type(b) == "table" and #b == 4
        for i = 1, 4 do
            ok = ok and type(b[i]) == "number"
        end
        if not (ok and b[1] < b[3] and b[2] < b[4]) then
            bad(`{at} is a box [back, bottom, front, top] in metres, or a list of them, back < front, bottom < top`)
            return {}
        end
    end
    return list
end
local function pair(v, at, bad, what)
    if #v == 0 then return nil end
    if #v ~= 2 or type(v[1]) ~= "number" or type(v[2]) ~= "number" then
        bad(`{at} needs {what}`)
        return nil
    end
    return v
end
function M.flight(up, gravity)
    local y, v, n = 0.001, up, 0
    repeat
        v -= gravity / 60
        y += v / 60
        n += 1
    until (y <= 0 and v < 0) or n >= 600
    return n
end

function M.make(name, raw, who, at, bad)
    at = `{at}: [move.{name}]`
    local head = {}
    for k, v in raw do
        if not PARTS[k] and k ~= "input" then head[k] = v end
    end
    local m = fill(head, MOVE, at, bad, CHOICE)
    m.name = name
    if m.title == "" then m.title = name end
    for k, d in PARTS do
        m[k] = if raw[k] then fill(raw[k], d, `{at} {k}`, bad) else nil
    end
    local input = raw.input or {}
    if type(input) == "string" then input = { input } end
    m.inputs = {}
    m.shown = input[1] or ""
    for _, text in input do
        table.insert(m.inputs, keys.parse(text, function(t) bad(`{at}: input {t}`) end))
    end
    if #m.inputs == 0 then bad(`{at}: input is missing, for example input = "236+heavy"`) end
    local first = m.inputs[1] or { motion = {}, mask = 0, buttons = 0 }
    m.long, m.buttons = #first.motion, first.buttons
    if m.from == "" then
        local d = m.long == 1 and first.motion[1].dir or 5
        local any = m.long > 1 or m.kind == "throw" or #m.after > 0
        m.from = if any then "ground" elseif d == 2 then "crouch" else "stand"
    end
    if m.level == "" then
        m.level = if m.kind == "throw" then "throw" elseif m.from == "air" then "over" else "mid"
    end
    if m.level == "throw" then m.grab = m.grab or fill({}, PARTS.grab, at, bad) end
    for _, k in { "startup", "active", "recovery", "hits", "gap" } do
        if m[k] % 1 ~= 0 or m[k] < 0 then
            bad(`{at}: {k} counts steps of 1/60 s, so it has to be a whole number from 0 up`)
            m[k] = MOVE[k]
        end
    end
    m.active, m.hits = math.max(m.active, 1), math.max(m.hits, 1)
    for k in NONE_KEYS do
        m[k] = M.boxes(m[k], `{at}: {k}`, bad)
    end
    m.launch = pair(m.launch, `{at}: launch`, bad, "two speeds in m/s: [away, up]")
    m.safe = pair(m.safe, `{at}: safe`, bad, "the first and the last step, for example [1, 8]")
    if #m.step > 0 and type(m.step[1]) == "number" then m.step = { m.step } end
    for _, s in m.step do
        if type(s) ~= "table" or #s ~= 3 then
            bad(`{at}: step is a list of [first step, last step, m/s], for example [[1, 6, 4]]`)
            m.step = {}
            break
        end
    end
    if m.shot then m.shot.box = M.boxes(m.shot.box, `{at} shot: box`, bad) end
    if #m.box == 0 and not m.shot then
        bad(`{at}: box is missing: where it hits, [back, bottom, front, top] in metres`)
    end
    local busy = m.startup + m.hits * m.active + (m.hits - 1) * m.gap
    if m.leap then
        local down = m.leap.at + M.flight(m.leap.up, who.jump.gravity) - 1 + m.leap.land
        if raw.recovery then
            bad(`{at}: with leap the recovery ends {m.leap.land} steps after the landing, see land`)
        end
        m.recovery = math.max(down - busy, 1)
        m.flight = down - m.leap.land
    end
    m.total = busy + m.recovery
    m.windows = {}
    for i = 0, m.hits - 1 do
        local from = m.startup + 1 + i * (m.active + m.gap)
        table.insert(m.windows, { from, from + m.active - 1 })
    end
    m.last = m.windows[#m.windows][2]
    local hits = m.startup + 1
    m.reach = if m.shot then 99 else 0
    for _, b in m.box do
        m.reach = math.max(m.reach, b[3])
    end
    for _, s in m.step do
        if s[1] <= hits then m.reach += math.max(math.min(s[2], hits) - s[1] + 1, 0) * s[3] / 60 end
    end
    if m.leap then m.reach += m.leap.side * math.max(hits - m.leap.at, 0) / 60 end
    local rest = m.total - (m.last - m.active + 1)
    if m.from == "air" then
        if m.stun == 0 then m.stun = 18 end
        if m.block_stun == 0 then m.block_stun = 14 end
    end
    if m.stun == 0 then m.stun = rest + m.on_hit else m.on_hit = m.stun - rest end
    if m.block_stun == 0 then m.block_stun = rest + m.on_block else m.on_block = m.block_stun - rest end
    if m.level ~= "throw" and (m.stun < 1 or m.block_stun < 1) then
        bad(`{at}: on_hit and on_block have to be more than {-rest}, somebody hit is stunned for at least one step`)
        m.stun, m.block_stun = math.max(m.stun, 1), math.max(m.block_stun, 1)
    end
    if m.stop < 0 then m.stop = stop_for(m.damage) end
    if m.gain < 0 then m.gain = if m.cost > 0 then 0 else m.damage end
    if m.grab and m.grab.at > m.grab.steps then
        bad(`{at} grab: at = {m.grab.at} is later than steps = {m.grab.steps}`)
    end
    if m.grab then
        m.grab.launch = pair(m.grab.launch, `{at} grab: launch`, bad, "two speeds in m/s: [away, up]") or { 2.4, 3.4 }
    end
    return m
end

function M.sorted(all)
    local list = {}
    for _, m in all do
        table.insert(list, m)
    end
    table.sort(list, function(a, b)
        if a.priority ~= b.priority then return a.priority > b.priority end
        if a.long ~= b.long then return a.long > b.long end
        if a.buttons ~= b.buttons then return a.buttons > b.buttons end
        return a.name < b.name
    end)
    for i, m in list do
        m.n = i
    end
    return list
end
return M
