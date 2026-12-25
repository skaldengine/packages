local boxes = require("@duel/boxes")
local core = require("@duel/core")
local desc = require("@duel/desc")
local dummy = require("@duel/dummy")
local hud = require("@duel/hud")
local keys = require("@duel/keys")
local mind = require("@duel/mind")
local rules = require("@duel/rules")
local show = require("@duel/show")

local D = { core = core, keys = keys, look = hud.look, words = hud.words, frames = desc.frames, all = desc.all }
D.define, D.rules = desc.define, rules.define
D.levels, D.stances, D.stance_titles = rules.levels, dummy.STANCES, dummy.TITLES
D.now = nil
local OPTIONS = {
    fighters = false, seats = false, rules = false, origin = false, turn = false, paint = false, names = false,
    training = false, level = "normal", seed = false, buttons = false, hud = true, camera = true, on_over = false,
}
local SEAT = { input = true, level = true, dummy = true, name = true, read = true }

local G = {}
G.__index = G

local function seed_of(law) return if law.seed > 0 then law.seed else math.floor(rand() * 2000000000) + 1 end

local function lay(o)
    local raw = {}
    if type(o.rules) == "table" then
        raw = table.clone(o.rules)
    elseif o.rules then
        if not o.training then return rules.load(o.rules) end
        for k, v in data(`{rules.dir}/{o.rules}`) do
            raw[k] = v
        end
    end
    if o.training then raw.time, raw.refill = 0, true end
    return rules.define(if o.training then "training" else "duel", raw)
end

function D.new(opts)
    local o = table.clone(OPTIONS)
    for k, v in opts do
        if OPTIONS[k] == nil then error(`@duel has no option '{k}', see docs/duel.md of the package`, 2) end
        o[k] = v
    end
    if type(o.fighters) ~= "table" or #o.fighters ~= 2 then
        error(`@duel needs fighters = \{ "name", "name" }, two files from fighters/`, 2)
    end
    local law = lay(o)
    local who = { desc.load(o.fighters[1]), desc.load(o.fighters[2]) }
    local fight = core.new(law, who, o.seed or seed_of(law))
    local g = setmetatable({
        fight = fight, s = fight.s, law = law, who = who, o = o, acc = 0, dt = 0, seats = {}, view = nil,
        hud = hud.new(fight), boxes = boxes.new(fight),
        show_boxes = false, show_data = o.training, show_inputs = o.training,
        over = false,
    }, G)
    g.hud.name = o.names or nil
    for i = 1, 2 do
        g:sit(i, o.seats and o.seats[i] or if i == 1 then { input = input } elseif o.training then { dummy = true }
            else { level = o.level })
    end
    g.view = show.new(fight, { origin = o.origin or nil, turn = o.turn or nil, paint = o.paint or nil })
    D.now = g
    return g
end
function G:sit(i, seat)
    for k in seat do
        if not SEAT[k] then error(`@duel: a seat has no '{k}'. Known: input, level, dummy, name, read`, 2) end
    end
    local s = { input = seat.input, read = seat.read, mind = nil, dummy = nil }
    if seat.level then
        if not self.law.level[seat.level] then
            error(`@duel: there is no level "{seat.level}". Known: {table.concat(rules.levels, ", ")}`, 2)
        end
        s.mind = mind.new(seat.level)
    elseif seat.dummy then
        s.dummy = dummy.new(self.o.level)
    end
    self.s[`mind_{i}`], self.s[`dummy_{i}`] = s.mind, s.dummy
    self.seats[i] = s
    if seat.name then
        self.hud.name = self.hud.name or { self.who[1].title, self.who[2].title }
        self.hud.name[i] = seat.name
    end
end
function G:partner() return self.s.dummy_2 or self.s.dummy_1 end

local function code(g, i)
    local seat, s = g.seats[i], g.fight.s
    if s[`mind_{i}`] then return mind.think(g.fight, i, s[`mind_{i}`]) end
    if s[`dummy_{i}`] then return dummy.think(g.fight, i, s[`dummy_{i}`]) end
    if seat.read then return seat.read(g, i) end
    if seat.input then return keys.read(seat.input, g.o.buttons or nil) end
    return keys.NONE
end
function G:step(c1, c2)
    local s = self.fight.s
    local before = { v3(s[1].x, s[1].y, 0), v3(s[2].x, s[2].y, 0) }
    core.step(self.fight, c1, c2)
    boxes.hear(self.boxes, c1, c2)
    hud.hear(self.hud)
    self.view:stepped(before)
    if s.phase == "over" and not self.over then
        self.over = true
        if self.o.on_over then self.o.on_over(s.over, self) end
    end
end
local function turn(g)
    local c1, c2 = code(g, 1), code(g, 2)
    local d = g:partner()
    if d and d.mode == "record" then
        local mine = if g.s.dummy_2 then c1 else c2
        dummy.take(d, mine)
        if g.s.dummy_2 then
            c1, c2 = keys.NONE, mine
        else
            c1, c2 = mine, keys.NONE
        end
    end
    g:step(c1, c2)
end
function G:tick(dt)
    self.dt = dt
    local k = 1
    if math.abs(dt - core.STEP) < 1e-5 then
        turn(self)
    elseif dt > 0 then
        self.acc = math.min(self.acc + dt, core.STEP * 6)
        while self.acc >= core.STEP - 1e-6 do
            self.acc -= core.STEP
            turn(self)
        end
        k = math.clamp(self.acc / core.STEP, 0, 1)
    end
    self.view:frame(dt, k)
    if self.o.camera then self.view:look(dt) end
end
function G:draw()
    if self.show_boxes then boxes.boxes(self.boxes, self.view) end
    if self.o.hud then hud.draw(self.hud, self.dt) end
    if self.show_data then boxes.data(self.boxes) end
    if self.show_inputs then
        boxes.inputs(self.boxes, 1)
        if not self.o.training then boxes.inputs(self.boxes, 2) end
    end
    self.dt = 0
end

function G:reset(at)
    core.reset(self.fight)
    local s = self.fight.s
    s.phase = "fight"
    if at then
        local side = if at == "left" then -1 else 1
        local edge = self.law.width / 2 - self.who[1].body.width / 2
        s[2].x, s[1].x = side * edge, side * (edge - self.law.start * 0.6)
        s[1].face, s[2].face = side, -side
    end
    self.view.fast = { true, true }
    self.view:stepped({ v3(s[1].x, 0, 0), v3(s[2].x, 0, 0) })
end
function G:stance(name)
    local d = self:partner()
    if not d then return nil end
    if name and not table.find(dummy.STANCES, name) then
        error(`@duel: there is no stance "{name}". Known: {table.concat(dummy.STANCES, ", ")}`, 2)
    end
    local i = (table.find(dummy.STANCES, d.stance) or 0) % #dummy.STANCES + 1
    d.stance = name or dummy.STANCES[i]
    if d.stance == "play" and #d.tape == 0 and not name then d.stance = "mind" end
    return dummy.TITLES[d.stance]
end
function G:record()
    local d = self:partner()
    if not d then return false end
    dummy.record(d)
    return d.mode == "record"
end

function G:save() return core.copy(self.fight.s) end
function G:load(state)
    self.fight.s = core.copy(state)
    self.s = self.fight.s
    self.view.fast = { true, true }
end
function G:sum() return core.sum(self.fight.s) end
function G:remove()
    self.view:remove()
    if D.now == self then D.now = nil end
end
return D
