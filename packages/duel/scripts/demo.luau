local duel = require("@duel")

duel.define("rook", data("demo/rook"))
duel.define("vale", data("demo/vale"))

local RULES = data("demo/rules")
local LEVEL = "normal"
local game, rest = nil, 0

store.events, store.moves, store.result = {}, {}, nil

on("duel", function(event)
    store.events[event.kind] = (store.events[event.kind] or 0) + 1
    if event.kind == "move" then store.moves[`{event.by} {event.move}`] = true end
end)

local function begin(wish: string)
    if game then game:remove() end
    store.wish, store.result, rest = wish, nil, 0
    local seats = { { input = input }, { level = LEVEL } }
    if wish == "watch" then seats = { { level = "hard" }, { level = "hard" } } end
    if wish == "training" then seats[2] = { dummy = true } end
    game = duel.new({
        fighters = { "rook", "vale" },
        rules = RULES,
        seats = seats,
        training = wish == "training",
        seed = if wish == "watch" then 7 else nil,
        on_over = function(winner) store.result = winner end,
    })
end

function start()
    begin(store.wish or "play")
    fade_to(1, 0.4)
end
function tick(dt)
    game:tick(dt)
    if store.next then
        local wish = store.next
        store.next = nil
        begin(wish)
    elseif store.result then
        rest += dt
        if rest > 4 then begin(store.wish) end
    end
end
function draw()
    game:draw()
end
