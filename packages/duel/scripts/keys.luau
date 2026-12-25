local K = {}
K.BUTTONS = { "light", "medium", "heavy", "special", "throw" }
local COUNT = #K.BUTTONS
local KEEP = 24
local TOGETHER = 3

function K.pack(x, y, down)
    local col = if x > 0.5 then 2 elseif x < -0.5 then 0 else 1
    local row = if y > 0.5 then 2 elseif y < -0.5 then 0 else 1
    local mask = 0
    for i, n in K.BUTTONS do
        if down and down[n] then mask += 2 ^ (i - 1) end
    end
    return row * 3 + col + 1 + mask * 16
end
K.NONE = 5
function K.action(button, names) return names and names[button] or `duel_{button}` end
function K.read(input, names)
    local down = {}
    for _, n in K.BUTTONS do
        down[n] = input:down(K.action(n, names))
    end
    return K.pack(input.x, input.y, down)
end
function K.dir(code) return code % 16 end
function K.mask(code) return code // 16 end
function K.has(mask, i) return mask // 2 ^ (i - 1) % 2 >= 1 end
function K.turned(dir, face)
    if face > 0 then return dir end
    local col = (dir - 1) % 3
    return dir - col + 2 - col
end
function K.col(dir) return (dir - 1) % 3 - 1 end
function K.row(dir) return (dir - 1) // 3 - 1 end

function K.parse(text, bad)
    local out = { motion = {}, mask = 0, buttons = 0 }
    for part in string.gmatch(text, "[^+%s]+") do
        local i = table.find(K.BUTTONS, part)
        if i then
            if not K.has(out.mask, i) then
                out.mask += 2 ^ (i - 1)
                out.buttons += 1
            end
        elseif string.match(part, "^[%d%[%]]+$") and #out.motion == 0 then
            for hold, d in string.gmatch(part, "(%[?)([1-9])%]?") do
                table.insert(out.motion, { dir = tonumber(d), hold = hold == "[" })
            end
        else
            bad(`"{text}": '{part}' is neither a direction such as 236 nor one of {table.concat(K.BUTTONS, ", ")}`)
        end
    end
    if out.buttons == 0 then bad(`"{text}" has no button`) end
    return out
end

function K.new()
    local ages = table.create(COUNT, 99)
    return { now = K.NONE, runs = {}, held = 0, ages = ages, want = {}, age = 99, low = false, dash = 0, dash_age = 99 }
end

local function done(k, m, face, law)
    local n, gap = #m.motion, 0
    local i = #k.runs
    while n > 0 and i > 0 do
        local want, run = m.motion[n], k.runs[i]
        local dir = K.turned(run[1], face)
        if want.hold then
            local function fits(d) return if want.dir == 2 then K.row(d) < 0 else K.col(d) == K.col(want.dir) end
            local long = 0
            while i > 0 and fits(K.turned(k.runs[i][1], face)) do
                long += k.runs[i][2]
                i -= 1
            end
            if long >= law.charge then
                n -= 1
                gap = 0
                continue
            elseif long > 0 then
                return false
            end
        elseif dir == want.dir then
            n -= 1
            gap = 0
        end
        gap += run[2]
        if gap > law.motion and n > 0 then return false end
        i -= 1
    end
    return n == 0
end
local function direction(k, m, face)
    local dir = K.turned(K.dir(k.now), face)
    local want = m.motion[1].dir
    if want == 2 then return K.row(dir) < 0 end
    if want == 8 or want == 5 then return true end
    if want == 4 or want == 6 then return K.col(dir) == K.col(want) and K.row(dir) == 0 end
    return dir == want
end

function K.feed(k, code, face, moves, law)
    local dir, mask = K.dir(code), K.mask(code)
    local last = k.runs[#k.runs]
    k.now = code
    if last and last[1] == dir then
        last[2] += 1
    else
        table.insert(k.runs, { dir, 1 })
        if #k.runs > KEEP then table.remove(k.runs, 1) end
        local n = #k.runs
        local a, b = k.runs[n - 2], k.runs[n - 1]
        if (dir == 4 or dir == 6) and a and a[1] == dir and b[1] == 5 and a[2] <= law.double and b[2] <= law.double then
            k.dash, k.dash_age = K.col(dir), 0
        end
    end
    local new = false
    for i = 1, COUNT do
        if K.has(mask, i) and not K.has(k.held, i) then
            k.ages[i] = 0
            new = true
        else
            k.ages[i] = math.min(k.ages[i] + 1, 99)
        end
    end
    k.held = mask
    if not new then return end
    local want = {}
    for n, m in moves do
        for _, input in m.inputs do
            local ok = input.buttons > 0
            for i = 1, COUNT do
                if K.has(input.mask, i) and k.ages[i] > TOGETHER then ok = false end
            end
            local fresh = false
            for i = 1, COUNT do
                if K.has(input.mask, i) and k.ages[i] == 0 then fresh = true end
            end
            if ok and fresh and #input.motion > 0 then
                ok = if #input.motion == 1 then direction(k, input, face) else done(k, input, face, law)
            end
            if ok and fresh then
                table.insert(want, n)
                break
            end
        end
    end
    k.want, k.age, k.low = want, 0, K.row(dir) < 0
end
function K.grow(k)
    k.age = math.min(k.age + 1, 99)
    k.dash_age = math.min(k.dash_age + 1, 99)
end
function K.used(k)
    k.want, k.age = {}, 99
    k.dash, k.dash_age = 0, 99
end

function K.typed(input, face, charge)
    local out = {}
    local down = {}
    for i, n in K.BUTTONS do
        if K.has(input.mask, i) then down[n] = true end
    end
    local function put(dir, steps, held)
        local d = K.turned(dir, face)
        for _ = 1, steps do
            table.insert(out, K.pack(K.col(d), K.row(d), held))
        end
    end
    local last = 5
    for i, el in input.motion do
        if i > 1 and el.dir == last then put(5, 2) end
        put(el.dir, if el.hold then charge + 1 else 2)
        last = el.dir
    end
    put(last, 2, down)
    return out
end
return K
