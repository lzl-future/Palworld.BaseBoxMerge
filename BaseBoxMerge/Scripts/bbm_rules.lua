-- The same ordering governs the plan and the last check before a move.
local Rules={}
function Rules.accepts(b,item)
    if b.general then return false end
    if b.items then return b.items[item.id]==true end
    return b.allow[item.category]==true
end
function Rules.rank(b)
    if b.general then return math.huge end
    -- An explicit item whitelist precedes a whole-category filter.
    -- Within either mode fewer enabled entries mean a more specific box.
    local n=0
    for _,on in pairs(b.items or b.allow) do if on==true then n=n+1 end end
    return b.items and n or 0x100000000+n
end
return Rules
