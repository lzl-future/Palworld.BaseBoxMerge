-- Only suppress the stock gameplay widget layer. AHUD must keep drawing our canvas.
-- A distinct FName lets Palworld arbitrate concurrent requests from menus and mods.
local Visibility={}
function Visibility.new(log)
    local active
    local state={}
    local function change(a,hidden)
        local def=StaticFindObject("/Script/Pal.Default__PalDefine")
        assert(def and def:IsValid(),"PalDefine unavailable")
        -- Retrieve a fresh struct on both calls. UE4SS can recycle returned structs.
        local layer=def:UILayerTag_Game()
        assert(layer,"no gameplay layer")
        a.service:SetHUDLayerHideFlag(layer,FName("BaseBoxMerge_Overlay"),hidden)
    end
    function state.release()
        local a=active
        if not a then return true end
        local ok,err=pcall(function()
            -- Never apply a previous world's request to a new HUD service.
            if a.service:IsValid() then change(a,false) end
        end)
        if ok then
            active=nil
            log("stock HUD | released BaseBoxMerge flag")
        elseif not a.warned then
            a.warned=true
            log("stock HUD | release pending: "..tostring(err))
        end
        return ok
    end
    function state.acquire(ctx)
        if active and active.id==ctx.id and not active.warned then return true end
        if active and not state.release() then return false end
        local ok,err=pcall(function()
            local service=ctx.util:GetHUDService(ctx.pc)
            assert(service and service:IsValid(),"no HUD service")
            local a={id=ctx.id,service=service}
            change(a,true)
            active=a
        end)
        if ok then log("stock HUD | hidden gameplay layer")
        else log("stock HUD | unavailable: "..tostring(err)) end
        return ok
    end
    function state.changed(ctx)
        return active and active.id~=ctx.id
    end
    return state
end
return Visibility
