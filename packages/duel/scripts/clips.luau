local C = {}

local function probe(e, name, known)
    if known[name] then return known[name] end
    local hit = nil
    for _, ev in e:events(name) do
        if ev.name == "hit" then hit = ev.t end
    end
    local len = e:play(name, { fade = 0.01, speed = 1, hold = true })
    e:stop(0.01)
    known[name] = { len = math.max(len, 0.02), hit = hit }
    return known[name]
end
function C.survey(e, who)
    local known, missing = {}, {}
    local function look(name, at)
        if name == "" or known[name] then return end
        if not pcall(probe, e, name, known) then
            table.insert(missing, `'{name}' ({at})`)
        end
    end
    for k, name in who.clips do
        look(name, `[clips] {k}`)
    end
    for _, m in who.list do
        if m.clip == "" then
            table.insert(missing, `a clip for [move.{m.name}]`)
        else
            look(m.clip, `[move.{m.name}]`)
        end
        if m.grab then
            look(m.grab.clip, `[move.{m.name}] grab`)
        end
    end
    if #missing > 0 then
        table.sort(missing)
        error(`fighters/{who.name}.toml: these animations are not in anims/ of the character '{who.character}': `
            .. table.concat(missing, ", "), 0)
    end
    return known
end

function C.at(m, clip, t)
    local hit = if m.at >= 0 then m.at elseif clip.hit then clip.hit else clip.len * m.startup / m.total
    local first = m.startup + 1
    if t <= first then
        local lead = if m.kind == "super" then 0.6 else 0
        return hit * (lead + (1 - lead) * math.max(t, 0) / first)
    end
    local stay = math.min((m.last - first) / 60, (clip.len - hit) * 0.5)
    if t <= m.last then return hit + stay * (t - first) / math.max(m.last - first, 1) end
    local k = math.clamp((t - m.last) / math.max(m.recovery, 1), 0, 1)
    return hit + stay + (clip.len - hit - stay) * k
end

function C.of(f, foe, who, foe_who, known, foe_known, t, freeze, law)
    local c, act = who.clips, f.act
    local function over(name, len, fade)
        local clip = known[name]
        return name, clip.len * math.clamp(t / math.max(len, 1), 0, 1), fade or 0.05
    end
    local function run(name, fade)
        local clip = known[name]
        return name, math.min(t / 60, clip.len), fade or 0.06
    end
    if act == "move" or (act == "land" and f.move > 0 and who.list[f.move].leap) then
        local m = who.list[f.move]
        if act == "land" then t += m.flight end
        local clip = known[m.clip]
        if freeze > 0 then
            return m.clip, C.at(m, clip, 0) * (1 - freeze / law.pause.super), 0.08
        end
        return m.clip, C.at(m, clip, t), if m.startup < 6 then 0.035 else 0.06
    end
    if act == "grab" then
        local m = who.list[f.move]
        return over(if m.grab.clip ~= "" then m.grab.clip else m.clip, m.grab.steps, 0.05)
    end
    if act == "hold" then
        local m = foe_who.list[foe.move]
        if m and m.grab and m.grab.victim ~= "" and known[m.grab.victim] then
            return over(m.grab.victim, m.grab.at, 0.06)
        end
        return run(c.hold)
    end
    if act == "stand" then
        local walk = if f.walk == 0 then "" elseif f.walk == f.face then c.walk else c.back
        if walk == "" then return nil, 0, 0.1 end
        return walk, t / 60 % known[walk].len, 0.12
    end
    if act == "crouch" then return c.crouch, t / 60 % known[c.crouch].len, 0.07 end
    if act == "ready" then return c.land, 0, 0.05 end
    if act == "land" then return over(c.land, f.len + 4) end
    if act == "dash" or act == "backdash" then return over(c[act], f.len) end
    if act == "air" then return over(c.jump, 2 * who.jump.up / who.jump.gravity * 60) end
    if act == "block" then return run(if f.low then c.block_low else c.block, 0.035) end
    if act == "hurt" then
        local name = if f.low or f.sore then c.hit_low else c.hit
        local clip = known[name]
        local k = math.clamp(t / math.max(f.len, 1), 0, 1)
        return name, clip.len * k * k, 0.01
    end
    if act == "fall" then return run(c.fall, 0.05) end
    if act == "down" or act == "ko" then return run(c.down, 0.08) end
    if act == "rise" then return over(c.rise, f.len, 0.08) end
    if act == "part" then return over(c.part, f.len) end
    if act == "win" then return run(c.win, 0.2) end
    return nil, 0, 0.1
end
return C
