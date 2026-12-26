local body = require("@duel/body")
local strike = require("@duel/strike")
local G = {}

function G.fire(fight, f)
    if f.act ~= "move" or f.halted then return end
    local m = fight.who[f.side].list[f.move]
    if not m.shot or f.t ~= m.startup + 1 then return end
    local s, p = fight.s, m.shot
    s.shot_id += 1
    table.insert(s.shots, {
        id = s.shot_id, by = f.side, move = f.move, x = f.x + p.from[1] * f.face, y = f.y + p.from[2], face = f.face,
        life = p.life, hits = p.hits, wait = 0,
    })
    fight:event({ kind = "shot", by = f.side, move = m.name, x = f.x + p.from[1] * f.face, y = f.y + p.from[2] })
end
local function overlap(a, m, b, n)
    for _, p in m.shot.box do
        local l, lo, r, hi = strike.placed(p, a.x, a.y, a.face)
        for _, q in n.shot.box do
            local ql, qlo, qr, qhi = strike.placed(q, b.x, b.y, b.face)
            if l < qr and ql < r and lo < qhi and qlo < hi then return true end
        end
    end
    return false
end
function G.step(fight)
    local s, law = fight.s, fight.law
    local list = s.shots
    for _, p in list do
        local m = fight.who[p.by].list[p.move]
        p.x += m.shot.speed * p.face / 60
        p.life -= 1
        if p.wait > 0 then p.wait -= 1 end
        if math.abs(p.x) > law.width / 2 + 1 then p.life = 0 end
    end
    for i, a in list do
        for k = i + 1, #list do
            local b = list[k]
            if a.by ~= b.by and a.hits > 0 and b.hits > 0
                and overlap(a, fight.who[a.by].list[a.move], b, fight.who[b.by].list[b.move])
            then
                a.hits -= 1
                b.hits -= 1
                fight:event({ kind = "clash", by = a.by, x = (a.x + b.x) / 2, y = (a.y + b.y) / 2 })
            end
        end
    end
end
function G.hits(fight)
    local s = fight.s
    for _, p in s.shots do
        local d, a = s[3 - p.by], s[p.by]
        local m = fight.who[p.by].list[p.move]
        if p.hits <= 0 or p.life <= 0 or p.wait > 0 then continue end
        local boxes = body.hurt(d, fight.who[d.side])
        for _, b in m.shot.box do
            local l, lo, r, hi = strike.placed(b, p.x, p.y, p.face)
            local x, y = nil, nil
            for _, h in boxes do
                local hl, hlo, hr, hhi = strike.placed(h, d.x, d.y, d.face)
                if l < hr and hl < r and lo < hhi and hlo < hi then
                    x, y = (math.max(l, hl) + math.min(r, hr)) / 2, (math.max(lo, hlo) + math.min(hi, hhi)) / 2
                end
            end
            local c = x and strike.meets(fight, d, m, m.hits, x, y, p.x - p.face * 0.5)
            if c then
                strike.land(fight, a, d, c, true)
                p.hits -= 1
                p.wait = m.stop + 4
                break
            end
        end
    end
    for i = #s.shots, 1, -1 do
        if s.shots[i].hits <= 0 or s.shots[i].life <= 0 then table.remove(s.shots, i) end
    end
end
return G
