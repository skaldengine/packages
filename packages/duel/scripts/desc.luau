local fill = require("@skald/sheet").fill
local moves = require("@duel/moves")
local rules = require("@duel/rules")
local D = { dir = "fighters", sheets = {} }

local HEAD = { title = "", about = "", character = "", health = 1000, paint = {}, tint = {}, scale = 1, order = 0 }
local PARTS = {
    body = {
        stand = { -0.28, 0, 0.30, 1.72 }, crouch = { -0.30, 0, 0.34, 1.12 },
        air = { -0.28, 0.25, 0.30, 1.6 }, width = 0.6,
        walk = 2.7, back = 2.1,
    },
    dash = { steps = 17, speed = 6.6 },
    backdash = { steps = 22, speed = 5.2, safe = 7 },
    jump = { ready = 4, up = 7.4, side = 2.7, back = 2.4, gravity = 21, land = 3 },
    clips = {
        stand = "guard", crouch = "crouch", walk = "", back = "", dash = "dash", backdash = "backdash", jump = "jump",
        land = "crouch", block = "block", block_low = "block_low", hit = "hit", hit_low = "hit_low", fall = "fall",
        down = "down", rise = "rise", hold = "held", part = "part", win = "win", intro = "",
    },
}
D.PARTS = PARTS

local function whole(name, raw, bad)
    if raw.like == nil then return raw end
    local base = data(`{D.dir}/{raw.like}`)
    if base.like ~= nil then bad(`{D.dir}/{name}.toml: like = "{raw.like}" stands on another fighter itself`) end
    local all = table.clone(base)
    for k, v in raw do
        if (PARTS[k] or k == "move") and type(base[k]) == "table" then
            local part = {}
            for n, x in base[k] do
                part[n] = x
            end
            for n, x in v do
                part[n] = x
            end
            all[k] = part
        else
            all[k] = v
        end
    end
    all.like = nil
    return all
end

function D.make(name, raw, bad)
    raw = whole(name, raw, bad)
    local at = `{D.dir}/{name}.toml`
    local head = {}
    for k, v in raw do
        if not PARTS[k] and k ~= "move" then head[k] = v end
    end
    local f = fill(head, HEAD, at, bad)
    f.name = name
    if f.title == "" then f.title = name end
    if f.character == "" then bad(`{at}: character is missing, the name of a file in characters/`) end
    for k, d in PARTS do
        f[k] = fill(raw[k] or {}, d, `{at}: [{k}]`, bad)
    end
    for _, k in { "stand", "crouch", "air" } do
        f.body[k] = moves.boxes(f.body[k], `{at}: [body] {k}`, bad)
        if #f.body[k] == 0 then f.body[k] = { PARTS.body[k] } end
    end
    f.move = {}
    for n, m in raw.move or {} do
        f.move[n] = moves.make(n, m, f, at, bad)
    end
    if not next(f.move) then bad(`{at}: a fighter needs moves, for example [move.jab]`) end
    local KINDS = { "normal", "command", "special", "super", "throw", "jump", "dash" }
    for n, m in f.move do
        for _, c in m.cancel do
            if not table.find(KINDS, c) and not f.move[c] then
                bad(`{at}: [move.{n}] cancel = "{c}" is neither a move nor one of {table.concat(KINDS, ", ")}`)
            end
        end
        for _, c in m.after do
            if not f.move[c] then bad(`{at}: [move.{n}] after = "{c}": there is no such move`) end
        end
    end
    f.list = moves.sorted(f.move)
    return rules.freeze(f)
end

function D.load(name)
    if D.sheets[name] then return D.sheets[name] end
    local wrong = {}
    local f = D.make(name, data(`{D.dir}/{name}`), function(t) table.insert(wrong, t) end)
    if #wrong > 0 then error(table.concat(wrong, "\n"), 0) end
    D.sheets[name] = f
    return f
end
function D.define(name, raw)
    D.sheets[name] = D.make(name, raw, function(t) error(t, 0) end)
    return D.sheets[name]
end
function D.all()
    local list = folder(D.dir)
    table.sort(list, function(a, b)
        local x, y = data(`{D.dir}/{a}`).order or 0, data(`{D.dir}/{b}`).order or 0
        if x ~= y then return x < y end
        return a < b
    end)
    return list
end

function D.frames(name)
    local f, out = D.load(name), {}
    for _, m in f.list do
        table.insert(out, {
            name = m.name, title = m.title, input = m.shown, level = m.level, startup = m.startup, active = m.active,
            hits = m.hits, recovery = m.recovery, total = m.total, damage = m.damage,
            on_hit = if m.launch or m.level == "throw" then "down" elseif m.from == "air" then "–" else m.on_hit,
            on_block = if m.level == "throw" or m.from == "air" then "–" else m.on_block,
            from = m.from, kind = m.kind, cost = m.cost,
        })
    end
    return out
end

function D.check()
    local wrong = {}
    local function bad(t) table.insert(wrong, t) end
    for dir, one in { [D.dir] = D.make, [rules.dir] = rules.make } do
        for _, n in folder(dir) do
            local ok, e = pcall(function() one(n, data(`{dir}/{n}`), bad) end)
            if not ok then bad(tostring(e)) end
        end
    end
    return wrong
end
return D
