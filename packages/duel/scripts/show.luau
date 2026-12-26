local body = require("@duel/body")
local clips = require("@duel/clips")
local S = {}
S.__index = S

local SPARKS = {
    hit = { kind = "sparks", count = 26, spread = 4, size = 0.012, life = 0.3, gravity = 6 },
    heavy = { kind = "sparks", count = 60, spread = 6.5, size = 0.016, life = 0.42, gravity = 7 },
    block = { kind = "dust", count = 10, spread = 1.4, size = 0.06, life = 0.3 },
    land = { kind = "dust", count = 9, spread = 1.1, size = 0.09, life = 0.5 },
}

function S.new(fight, o)
    local s = setmetatable({
        fight = fight, origin = o.origin or v3(0, 0, 0), turn = o.turn or 9, e = {}, known = {}, was = {}, at = {},
        clip = { "", "" }, acts = { "", "" }, shots = {}, fast = {}, gravity = {}, cam_x = 0, cam_y = 0,
        cam_d = 7, cut = true,
    }, S)
    for i = 1, 2 do
        local f, who = fight.s[i], fight.who[i]
        local paint = {}
        for k, v in who.paint do
            paint[k] = v
        end
        for k, v in o.paint and o.paint[i] or {} do
            paint[k] = v
        end
        local desc = {
            name = `duel_{i}`, character = who.character, pos = s:place(f.x, f.y), tags = { "duel_fighter" },
            scale = who.scale,
            paint = paint,
        }
        if #who.tint >= 3 then desc.tint = table.clone(who.tint) end
        local e = world:spawn(desc)
        e.solid = false
        e.accel = 4000
        e.yaw, e.mirrored = -f.face * (90 + s.turn), f.face < 0
        s.gravity[i] = e.gravity
        s.e[i] = e
        s.known[i] = clips.survey(e, who)
        s.at[i], s.was[i] = v3(f.x, f.y, 0), v3(f.x, f.y, 0)
        e:base(who.clips.stand)
    end
    return s
end
function S:place(x, y) return self.origin + v3(x, y, 0) end
function S:remove()
    for _, e in self.e do
        if e.alive then e:remove() end
    end
    for _, e in self.shots do
        if e.alive then e:remove() end
    end
    self.shots = {}
end
function S:stepped(before)
    for i = 1, 2 do
        local f = self.fight.s[i]
        self.was[i] = before[i]
        self.at[i] = v3(f.x, f.y, 0)
        if math.abs(f.x - before[i].x) > 0.6 then
            self.was[i] = self.at[i]
            self.fast[i] = true
        end
    end
    self:tell()
end

local function key(f) return `{f.act} {f.move} {f.side}` end
function S:pose(i, k, dt)
    local s, law = self.fight.s, self.fight.law
    local f, foe = s[i], s[3 - i]
    local e, who = self.e[i], self.fight.who[i]
    local still = s.freeze > 0 or f.halted
    local p = self.was[i] + (self.at[i] - self.was[i]) * k
    local shiver = if f.halted and (f.act == "hurt" or f.act == "fall" or f.act == "block")
        then (s.step % 4 - 1.5) * 0.012 else 0
    local to = self:place(p.x + shiver, p.y)
    local from = self.last and self.last[i] or to
    if self.fast[i] or dt <= 0 then
        from, self.fast[i] = to, nil
    end
    self.last = self.last or {}
    self.last[i] = to
    e.pos = from
    local way = (to - from) / math.max(dt, 0.001)
    e.vel = v3(way.x, 0, 0)
    local high = p.y > 0.0001 or from.y > to.y + 0.0001
    e.gravity = if high then 0 else self.gravity[i]
    if high then e.jump = way.y end
    e.yaw = -f.face * (90 + self.turn)
    e.mirrored = f.face < 0
    e.frozen = still and s.by ~= i and s.freeze > 0 or (f.halted and s.freeze == 0)

    local t = if still then f.t else math.max(f.t - 1 + k, 0)
    local name, time, fade = clips.of(f, foe, who, self.fight.who[3 - i], self.known[i], self.known[3 - i], t,
        if s.by == i then s.freeze else 0, law)
    local now = key(f)
    local again = self.acts[i] ~= now or (f.t <= 1 and self.age[i] > 1)
    self.acts[i], self.age[i] = now, f.t
    if not name then
        if self.clip[i] ~= "" then e:stop(fade) end
        self.clip[i] = ""
        return
    end
    if self.clip[i] ~= name or (again and f.act ~= "crouch" and f.act ~= "stand" and f.act ~= "land") then
        e:play(name, { fade = fade, speed = 0, start = time, hold = true })
        self.clip[i] = name
    end
    e.clip_time = time
end

function S:fly(k)
    local alive = {}
    for _, p in self.fight.s.shots do
        local d = self.fight.who[p.by].list[p.move].shot
        alive[p.id] = true
        if d.model == "" and d.trail == "" then continue end
        local e = self.shots[p.id]
        local at = self:place(p.x - d.speed * p.face / 60 * (1 - k), p.y)
        if not e or not e.alive then
            e = world:spawn({ pos = at, scale = d.scale, glow = d.glow, model = if d.model ~= "" then d.model else nil,
                rot = { -90 * p.face, 0, 0 } })
            self.shots[p.id] = e
            if d.trail ~= "" then fx:play(d.trail, { follow = e }) end
        end
        e.pos = at
        if d.spin ~= 0 then e:rotate(-90 * p.face, 0, p.life * d.spin / 60) end
    end
    for id, e in self.shots do
        if not alive[id] then
            if e.alive then e:remove() end
            self.shots[id] = nil
        end
    end
end

function S:frame(dt, k)
    self.age = self.age or { 0, 0 }
    for i = 1, 2 do
        self:pose(i, k, dt)
    end
    self:fly(k)
end

function S:sound(name, at, vol)
    if name and name ~= "" then audio:play(name, { pos = at, vol = vol or 1 }) end
end
function S:spark(sort, own, at, side)
    local name = if own and own ~= "" then own else self.fight.law.effects[sort] or ""
    if name ~= "" then
        fx:play(name, { pos = at })
    elseif SPARKS[sort] then
        local b = table.clone(SPARKS[sort])
        b.pos, b.vel = at, v3((side or 0) * 2.2, if sort == "land" then 0.3 else 1.4, 0.6)
        fx:burst(b)
    end
end
function S:tell()
    local fight = self.fight
    local law = fight.law
    local snd = law.sounds
    for _, ev in fight.events do
        local at = self:place(ev.x or 0, ev.y or 1) + v3(0, 0, 0.25)
        local m = ev.move and ev.by > 0 and fight.who[ev.by].move[ev.move]
        local k = ev.kind
        if k == "hit" or k == "throw" then
            local heavy = ev.heavy
            local side = fight.s[ev.by].face
            local usual = if heavy and snd.heavy ~= "" then snd.heavy else snd.hit
            self:sound(if m.hit_sound ~= "" then m.hit_sound else usual, at)
            self:spark(if heavy then "heavy" else "hit", m.hit_effect, at, side)
            if ev.counter and law.effects.counter ~= "" then fx:play(law.effects.counter, { pos = at }) end
            cam:shake(if m.shake > 0 then m.shake elseif heavy then 0.35 else 0.1)
            local e = self.e[ev.to]
            if k == "hit" then e:flinch(v3(side * (if heavy then 3 else 1.6), 0, 0), at) end
        elseif k == "block" or k == "armour" then
            self:sound(snd.block, at)
            self:spark("block", nil, at, fight.s[ev.by].face)
        elseif k == "move" then
            self:sound(if m.sound ~= "" then m.sound else snd.whiff, at)
            if m.effect ~= "" then fx:play(m.effect, { pos = at + v3(0, 1, 0) }) end
        elseif k == "super" then
            self:sound(snd.super, at)
            self:spark("super", nil, at)
        elseif k == "grab" or k == "part" then
            self:sound(if k == "grab" then snd.throw else snd.part, at)
        elseif k == "land" then
            self:sound(snd.land, at, 0.7)
            if ev.act == "fall" then self:spark("land", nil, at - v3(0, 0.02, 0)) end
        elseif k == "jump" then
            self:sound(snd.jump, at, 0.7)
        elseif k == "shot" then
            self:sound(snd.shot, at)
        elseif k == "clash" or k == "wall" then
            self:sound(snd.heavy, at)
            self:spark("heavy", nil, at)
        elseif k == "round" then
            self:sound(if ev.why == "ko" then snd.ko else "", at)
            self:spark("ko", nil, self:place(0, 1))
        elseif k == "fight" then
            self:sound(snd.round, at)
        elseif k == "over" then
            self:sound(snd.win, at)
        end
        emit("duel", ev)
    end
end

function S:look(dt)
    local law, s = self.fight.law, self.fight.s
    local c = law.camera
    local last = self.last or {}
    local a, b = last[1] or self:place(s[1].x, 0), last[2] or self:place(s[2].x, 0)
    local wide = math.tan(math.rad(c.fov / 2)) * ui.width / 1080
    local need = (math.abs(a.x - b.x) / 2 + c.side) / wide
    local high = math.max(a.y, b.y) - self.origin.y
    local d = math.clamp(math.max(need, c.near + high * 0.7), c.near, c.far)
    local x = (a.x + b.x) / 2
    local edge = math.max(law.width / 2 - d * wide * 0.72, 0)
    x = self.origin.x + math.clamp(x - self.origin.x, -edge, edge)
    local y = high * c.lift
    if s.phase == "end" and s.left > law.pause.over - 70 then d = math.max(d * 0.82, c.near * 0.8) end
    if s.freeze > 0 then
        local e = if s.by == 1 then a else b
        x, d = x + (e.x - x) * 0.55, d * 0.74
    end
    local k = if self.cut then 1 else 1 - math.exp(-c.follow * dt)
    self.cam_x += (x - self.cam_x) * k
    self.cam_y += (y - self.cam_y) * k
    self.cam_d += (d - self.cam_d) * k
    local from = v3(self.cam_x, self.origin.y + c.height + c.rise + self.cam_y, self.origin.z + self.cam_d)
    cam.pos = from
    cam.target = v3(self.cam_x, self.origin.y + c.height + self.cam_y, self.origin.z)
    cam.fov = c.fov
    if self.cut then
        cam:cut()
        self.cut = false
    end
end
return S
