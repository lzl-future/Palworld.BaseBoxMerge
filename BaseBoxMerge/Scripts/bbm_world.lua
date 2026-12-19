-- Resolve the local player afresh. No player inventory or save files are used.
local W={}
local function valid(o) return o and o:IsValid() end
W.valid=valid
function W.get(path)
    local o=StaticFindObject(path)
    if valid(o) then return o end
end
function W.guid(v)
    if not v or v.A==nil or v.B==nil or v.C==nil or v.D==nil then return end
    if v.A==0 and v.B==0 and v.C==0 and v.D==0 then return end
    return table.concat({v.A,v.B,v.C,v.D},"/")
end
function W.guild(ctx)
    local group=ctx.state.GuildBelongTo
    if valid(group) then return W.guid(group:GetId()) end
end
function W.context()
    local pc=FindFirstOf("PalPlayerController")
    if not valid(pc) then error("请先进入单人世界。",0) end
    local world=pc:GetWorld()
    local util=W.get("/Script/Pal.Default__PalUtility")
    if not valid(world) or not util or not pc:IsLocalController() or not valid(world.AuthorityGameMode)
        or util:IsMultiplayer(pc)~=false then error("仅支持已关闭多人的本地单人世界。",0) end
    local state=pc:GetPalPlayerState()
    if not valid(state) or not valid(pc:GetDefaultPlayerCharacter()) then error("角色还未就绪。",0) end
    return {pc=pc,world=world,util=util,state=state,
        id=table.concat({world:GetAddress(),pc:GetAddress(),state:GetAddress()},"/")}
end
function W.free(ctx)
    if ctx.pc.bShowMouseCursor then return false end
    local st=W.get("/Script/Engine.Default__GameplayStatics")
    if st and st:IsGamePaused(ctx.pc) then return false end
    return true
end
return W
