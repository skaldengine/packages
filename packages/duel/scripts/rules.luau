local fill = require("@skald/sheet").fill
local R = { dir = "duels", sheets = {} }

local HEAD = {
    title = "", rounds = 2, time = 60, width = 14, start = 2.6, apart = 6.4,
    buffer = 6, motion = 12, charge = 40, double = 12,
    scaling = { 1, 1, 0.8, 0.7, 0.6, 0.5, 0.4, 0.3 }, least = 0.1, juggle = 5, weight = 0.05, fall = 19,
    refill = false, seed = 0,
}
local PARTS = {
    meter = { most = 300, bar = 100, start = 0, hit = 0.5, block = 0.25, hurt = 0.25, keep = true },
    counter = { damage = 1.2, stun = 4 },
    down = { steps = 34, quick = 12, rise = 20, safe = 5 },
    pause = { intro = 100, fight = 50, over = 200, super = 34, part = 22 },
    camera = { height = 1.12, fov = 32, near = 5.6, far = 9.6, side = 1.5, rise = 0.45, follow = 9, lift = 0.35 },
    sounds = {
        hit = "", heavy = "", block = "", whiff = "", throw = "", part = "", jump = "", land = "", shot = "",
        super = "",
        ko = "", round = "", win = "",
    },
    effects = { hit = "", heavy = "", block = "", counter = "", land = "", super = "", ko = "" },
}
R.LEVEL = {
    react = 18, block = 0.6, punish = 0.5, combo = 0.5, throw = 0.12, jump = 0.06, air = 0.5, attack = 0.5, wait = 16,
}
local LEVELS = {
    easy = { react = 30, block = 0.25, punish = 0.15, combo = 0.1, throw = 0.05, air = 0.1, attack = 0.25, wait = 40 },
    normal = { react = 22, block = 0.55, punish = 0.45, combo = 0.45, throw = 0.12, air = 0.45,
        attack = 0.45, wait = 22 },
    hard = { react = 16, block = 0.8, punish = 0.8, combo = 0.8, throw = 0.18, air = 0.75, attack = 0.6, wait = 12 },
    brutal = { react = 11, block = 0.94, punish = 0.97, combo = 0.97, throw = 0.22, air = 0.95,
        attack = 0.75, wait = 5 },
}
R.levels = { "easy", "normal", "hard", "brutal" }

local function freeze(t)
    if table.isfrozen(t) then return t end
    for _, v in t do
        if type(v) == "table" then freeze(v) end
    end
    return table.freeze(t)
end
R.freeze = freeze

function R.make(name, raw, bad)
    local at = `{R.dir}/{name}.toml`
    local head = {}
    for k, v in raw do
        if not PARTS[k] and k ~= "level" then head[k] = v end
    end
    local r = fill(head, HEAD, at, bad)
    r.name = name
    if r.title == "" then r.title = name end
    for k, d in PARTS do
        r[k] = fill(raw[k] or {}, d, `{at}: [{k}]`, bad)
    end
    r.level = {}
    for k, l in LEVELS do
        r.level[k] = fill(l, R.LEVEL, k, bad)
    end
    for k, l in raw.level or {} do
        local base = table.clone(r.level[k] or R.LEVEL)
        for n, v in fill(l, R.LEVEL, `{at}: [level.{k}]`, bad) do
            if l[n] ~= nil then base[n] = v end
        end
        r.level[k] = base
    end
    if #r.scaling == 0 then
        bad(`{at}: scaling needs at least one number, the share of the damage the first hit does`)
        r.scaling = { 1 }
    end
    for _, v in r.scaling do
        if type(v) ~= "number" then
            bad(`{at}: scaling is a list of numbers such as [1, 1, 0.8, 0.7]`)
            r.scaling = { 1 }
            break
        end
    end
    if r.apart > r.width then bad(`{at}: apart = {r.apart} is more than width = {r.width}`) end
    if r.start >= r.apart then bad(`{at}: start has to be less than apart`) end
    if r.rounds < 1 then bad(`{at}: rounds has to be at least 1, so many a fighter has to win`) end
    if r.meter.bar <= 0 then bad(`{at}: [meter] bar has to be more than 0`) end
    if r.camera.near > r.camera.far then bad(`{at}: [camera] near has to be less than far`) end
    return freeze(r)
end
function R.load(name)
    if R.sheets[name] then return R.sheets[name] end
    local wrong = {}
    local r = R.make(name, data(`{R.dir}/{name}`), function(t) table.insert(wrong, t) end)
    if #wrong > 0 then error(table.concat(wrong, "\n"), 0) end
    R.sheets[name] = r
    return r
end
function R.define(name, raw)
    R.sheets[name] = R.make(name, raw or {}, function(t) error(t, 0) end)
    return R.sheets[name]
end
return R
