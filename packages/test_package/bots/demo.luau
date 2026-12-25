-- scene: demo
-- time: 5
return function()
    if world:find("thing").pos.y > 0.99 then
        pass("the thing is at the top")
    end
    if time.now > 4 then
        fail("the thing did not rise")
    end
    return {}
end
