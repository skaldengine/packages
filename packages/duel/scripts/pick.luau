local desc = require("@duel/desc")
local glyphs = require("@skald/glyphs")
local keys = require("@duel/keys")
local P = {}
P.__index = P
P.words = { choose = "Choose a fighter", ready = "Ready", against = "against", other = "The other one is choosing" }

function P.new(o)
    local p = setmetatable({
        o = o, list = o.list or desc.all(), at = { 1, 1 }, ready = { false, false }, x = { 0, 0 }, e = {}, age = 0,
        origin = o.origin or v3(0, 0, 0), wait = 0, gone = false,
    }, P)
    if #p.list == 0 then error("@duel/pick: there are no fighters in fighters/", 2) end
    p.at[2] = if #p.list > 1 then 2 else 1
    for i = 1, 2 do
        p:dress(i)
    end
    return p
end
function P:dress(i)
    if self.e[i] and self.e[i].alive then self.e[i]:remove() end
    local who = desc.load(self.list[self.at[i]])
    local side = i * 2 - 3
    local paint = table.clone(who.paint)
    for k, v in self.o.paint and self.o.paint[i] or {} do
        paint[k] = v
    end
    local e = world:spawn({
        name = `duel_pick_{i}`, character = who.character, scale = who.scale, paint = paint,
        pos = self.origin + v3(side * (self.o.apart or 1.5), 0, 0),
    })
    e.solid = false
    e.yaw = side * 118
    e.mirrored = side > 0
    e:base(who.clips.stand)
    self.e[i] = e
end
function P:open(i)
    if self.ready[i] then return false end
    local s = self.o.seats
    return i == 1 or self.ready[1] or s[1].input ~= s[2].input
end
function P:remove()
    self.gone = true
    for _, e in self.e do
        if e.alive then e:remove() end
    end
end
function P:tick(dt)
    if self.gone then return end
    self.age += dt
    local open = { self:open(1), self:open(2) }
    local take, back = keys.action("light", self.o.buttons), keys.action("medium", self.o.buttons)
    for i, seat in self.o.seats do
        local input = seat.input
        local x = if input.x > 0.5 then 1 elseif input.x < -0.5 then -1 else 0
        local tapped = x ~= 0 and x ~= self.x[i]
        self.x[i] = x
        if self.age < 0.25 then continue end
        if open[i] then
            if tapped then
                self.at[i] = (self.at[i] - 1 + x) % #self.list + 1
                self:dress(i)
            end
            if input:pressed(take) then
                self.ready[i], self.wait = true, 0.5
            elseif input:pressed(back) and self.o.back and not self.ready[1] and not self.ready[2] then
                return self.o.back()
            end
        elseif self.ready[i] and input:pressed(back) and not (self.ready[1] and self.ready[2]) then
            self.ready[i] = false
        end
    end
    if self.ready[1] and self.ready[2] then
        self.wait -= dt
        if self.wait <= 0 then
            self:remove()
            self.o.done({ self.list[self.at[1]], self.list[self.at[2]] })
        end
    end
end
function P:look()
    local o = self.origin
    cam.pos, cam.target, cam.fov = o + v3(0, 1.45, 6.2), o + v3(0, 1.0, 0), 30
end
function P:draw()
    if self.gone then return end
    local W, mid = P.words, ui.width / 2
    ui:text(mid, 132, W.choose, { size = 56, align = 0.5, shadow = 0.8 })
    for i, seat in self.o.seats do
        local who = desc.load(self.list[self.at[i]])
        local x = mid + (i * 2 - 3) * math.min(ui.width * 0.27, 520)
        local a = if self:open(i) or self.ready[i] then 1 else 0.45
        ui:rect(x - 250, 792, 500, 168, { 0.02, 0.02, 0.03, 0.6 * a }, 10)
        ui:text(x, 846, who.title, { size = 44, align = 0.5, color = { 1, 0.95, 0.85, a }, shadow = 0.8 })
        for n, row in ui:wrap(who.about, 21, 460) do
            if n > 2 then break end
            ui:text(x, 850 + n * 30, row, { size = 21, align = 0.5, color = { 1, 1, 1, 0.75 * a }, weight = 0.06 })
        end
        if seat.name then ui:text(x, 772, seat.name, { size = 26, align = 0.5, color = { 1, 1, 1, 0.8 * a } }) end
        if self.ready[i] then
            ui:text(x, 942, W.ready, { size = 28, align = 0.5, color = { 1, 0.8, 0.28, 1 } })
        elseif self:open(i) then
            glyphs.arrow(x - 224, 830, -1, 0, 13, { 1, 1, 1, 0.9 })
            glyphs.arrow(x + 224, 830, 1, 0, 13, { 1, 1, 1, 0.9 })
            glyphs.hint(keys.action("light", self.o.buttons), W.ready, x - 60, 934, 34)
        end
    end
end
return P
