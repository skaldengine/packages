local core = require("@duel/core")
local duel = require("@duel")
local net = require("@skald/net")
local pick = require("@duel/pick")
local O = { line = {}, state = "waiting", game = nil, pick = nil, wins = 0 }
O.words = { waiting = "Waiting for an opponent", next = "You are next", place = "Place in the queue" }
local OPTIONS = {
    rules = false, origin = false, turn = false, paint = false, fighters = false, buttons = false,
    choose = true,
    share = true, pause = 4,
    training = true, on_over = false,
}
local o, step = nil, 0

local function clear()
    if O.game then O.game:remove() end
    if O.pick then O.pick:remove() end
    O.game, O.pick = nil, nil
end
local function name(p) return if p.name and p.name ~= "" then p.name else `Player {p.id}` end
local function alone()
    clear()
    O.state = "waiting"
    local p = O.line[1]
    if not p or not o.training then return end
    local list = o.fighters or duel.all()
    O.game = duel.new({
        fighters = { list[1], list[2] or list[1] }, seats = { { input = p.input }, { dummy = true } }, training = true,
        rules = o.rules, origin = o.origin, turn = o.turn, paint = o.paint, buttons = o.buttons,
    })
end
local function fight(names)
    clear()
    local a, b = O.line[1], O.line[2]
    O.state = "fight"
    O.game = duel.new({
        fighters = names, rules = o.rules, origin = o.origin, turn = o.turn, paint = o.paint, buttons = o.buttons,
        seats = { { input = a.input, name = name(a) }, { input = b.input, name = name(b) } },
        on_over = function(won)
            O.state, O.left = "over", o.pause
            O.wins = if won == 1 then O.wins + 1 else 1
            local loser = table.remove(O.line, 3 - won)
            table.insert(O.line, loser)
            if #O.line == 2 and won == 2 then
                O.line[1], O.line[2] = O.line[2], O.line[1]
            end
            if o.on_over then o.on_over(won, O.game) end
        end,
    })
end
local function begin()
    if #O.line < 2 then return alone() end
    clear()
    local list = o.fighters or duel.all()
    if not o.choose then return fight({ list[1], list[2] or list[1] }) end
    O.state = "pick"
    local a, b = O.line[1], O.line[2]
    O.pick = pick.new({
        seats = { { input = a.input, name = name(a) }, { input = b.input, name = name(b) } }, list = list,
        origin = o.origin or nil, paint = o.paint or nil, buttons = o.buttons or nil, done = fight,
    })
end
local function share()
    local g = O.game
    if not g or not o.share or step % 60 ~= 0 then return end
    local s = g.fight.s
    net.state.duel_step = s.step % 1000000
    net.state.duel_left, net.state.duel_right = math.max(s[1].hp, 0), math.max(s[2].hp, 0)
    net.state.duel_sum = core.sum(s) % 1000000
end

function O.start(opts)
    if o then error("@duel/online was already started in this scene", 2) end
    o = table.clone(OPTIONS)
    for k, v in opts or {} do
        if OPTIONS[k] == nil then error(`@duel/online has no option '{k}', see docs/duel.md of the package`, 2) end
        o[k] = v
    end
    if not net.server then error("@duel/online needs model = \"rollback\" in net.toml", 2) end
    net.on("join", function(p)
        table.insert(O.line, p)
        if #O.line <= 2 then begin() end
    end)
    net.on("leave", function(p)
        local i = table.find(O.line, p)
        if not i then return end
        table.remove(O.line, i)
        if i <= 2 then
            O.wins = 0
            begin()
        end
    end)
end
function O.tick(dt)
    step += 1
    if O.pick then
        O.pick:tick(dt)
        if O.pick then O.pick:look() end
    elseif O.game then
        O.game:tick(dt)
        if O.state == "over" then
            O.left -= dt
            if O.left <= 0 then begin() end
        end
    end
    share()
end
function O.draw()
    if O.pick then
        O.pick:draw()
    elseif O.game then
        O.game:draw()
    end
    local mid, look = ui.width / 2, { size = 30, align = 0.5, color = { 1, 1, 1, 0.9 }, shadow = 0.8 }
    if O.state == "waiting" then ui:text(mid, 178, O.words.waiting, look) end
    local i = net.me and table.find(O.line, net.me)
    if i and i > 2 then ui:text(mid, 178, if i == 3 then O.words.next else `{O.words.place} {i - 2}`, look) end
end
return O
