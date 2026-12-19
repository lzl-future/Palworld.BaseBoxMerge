-- Recreate only the 21 category definitions reported by the 1.1 runtime.
-- No world IDs or contents of player storage are recorded here.
package.path=script_dir.."/?.lua;"..package.path
local read=require("bbm_read")
local function lookup(items)
    local t={}
    for _,i in ipairs(items) do t[i]=true end
    return t
end
local function row(a,b,c) return {a=lookup(a),b=lookup(b),except=lookup(c)} end
local categories={
    Weapon=row({1,2},{},{16}),
    Armor=row({3},{},{}),
    Accessory=row({13,4},{},{}),
    Glider=row({10},{},{}),
    PalSphere=row({2},{16},{}),
    Ammo=row({7},{},{}),
    Food=row({8},{},{50,51,52}),
    Meal=row({8},{50,51,52},{}),
    Wood=row({5},{26},{}),
    Stone=row({5},{27},{}),
    Monster=row({5},{29},{}),
    Ore=row({5},{23},{}),
    Palegg=row({5},{30},{}),
    Proccessing=row({5},{28},{}),
    Ingot=row({5},{25},{}),
    MaterialOther=row({5},{},{23,25,26,27,28,29,30}),
    Blueprint=row({12},{},{}),
    WazaMachine=row({6},{34},{}),
    ComsumeUpgrade=row({6},{35,36,38,39,40,41,42,44,71},{}),
    ConsumeOther=row({6},{},{34,35,36,38,39,40,41,42,44,71}),
    Essential=row({9},{},{}),
}
local tests={
    {5,26,"Wood"},{5,27,"Stone"},{5,23,"Ore"},{5,25,"Ingot"},{5,28,"Proccessing"},{5,29,"Monster"},
    {5,30,"Palegg"},{5,24,"MaterialOther"},{2,16,"PalSphere"},{2,12,"Weapon"},{1,16,nil},
    {1,1,"Weapon"},{3,52,"Armor"},{13,20,"Accessory"},{4,22,"Accessory"},{10,20,"Glider"},
    {7,12,"Ammo"},{8,50,"Meal"},{8,51,"Meal"},{8,52,"Meal"},{8,49,"Food"},
    {6,34,"WazaMachine"},{6,35,"ComsumeUpgrade"},{6,71,"ComsumeUpgrade"},{6,45,"ConsumeOther"},
    {12,22,"Blueprint"},{9,22,"Essential"},{0,23,nil},{0,0,nil}
}
for _,t in ipairs(tests) do
    assert(read.match(categories,t[1],t[2])==t[3],"category mismatch "..t[1].."/"..t[2])
end
local modes={[0]="Category",[1]="Individual"}
local off={}
local c={FilterSettings={ActiveMode=0,CategoryFilterPreference={FilterOffList=off}},
    GetFilterOffList=function() return off end}
local all=read.filter(c,categories,modes)
assert(all.general)
for k in pairs(categories) do if k~="Ore" then off[#off+1]=k end end
local ore=read.filter(c,categories,modes)
assert(not ore.general and ore.allow.Ore and not ore.allow.Wood and ore.filterLabel=="矿石")
off[#off+1]="Ore"
local none=read.filter(c,categories,modes)
assert(not none.general and not next(none.allow))
print(("PASS: %d storage checks with 21 in-game filter definitions"):format(#tests+3))
