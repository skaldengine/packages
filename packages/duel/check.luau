local desc = require("@duel/desc")
local rules = require("@duel/rules")
local out = { wrong = desc.check(), models = {}, sounds = {}, effects = {} }

local function need(list, name, at)
    if name and name ~= "" then table.insert(list, { name, at }) end
end
for _, fighter in folder(desc.dir) do
    local at = `{desc.dir}/{fighter}.toml`
    for name, move in data(`{desc.dir}/{fighter}`).move or {} do
        local where = `{at}: [move.{name}]`
        need(out.sounds, move.sound, where)
        need(out.sounds, move.hit_sound, where)
        need(out.effects, move.effect, where)
        need(out.effects, move.hit_effect, where)
        if move.shot then
            need(out.models, move.shot.model, `{where} shot`)
            need(out.effects, move.shot.trail, `{where} shot`)
        end
    end
end
for _, law in folder(rules.dir) do
    local at, raw = `{rules.dir}/{law}.toml`, data(`{rules.dir}/{law}`)
    for key, sound in raw.sounds or {} do
        need(out.sounds, sound, `{at}: [sounds] {key}`)
    end
    for key, effect in raw.effects or {} do
        need(out.effects, effect, `{at}: [effects] {key}`)
    end
end
return out
