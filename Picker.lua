local _, Q = ...
local cache, undo, candidates = {}, {}, {}
local index, lastKey = 1, nil
local strata = {BACKGROUND=1,LOW=2,MEDIUM=3,HIGH=4,DIALOG=5,FULLSCREEN=6,FULLSCREEN_DIALOG=7,TOOLTIP=8}

local function public(value) return not canaccessvalue or canaccessvalue(value) end
local function allowedName(name)
    return type(name)=="string" and name:match("^[%a_][%w_]*$")
        and name~="UIParent" and name~="WorldFrame" and name~="GameTooltip"
        and not name:match("^HUDHush") and not name:match("^QuietCombat") and not name:match("^GameTooltip")
end
local function describe(frame)
    if not frame or not frame.GetName or not frame.GetRect or not frame.SetAlpha then return end
    if frame.IsForbidden and frame:IsForbidden() then return end
    local name=frame:GetName()
    if not public(name) or not allowedName(name) or _G[name]~=frame then return end
    local ancestor=frame
    for _=1,30 do
        if not ancestor then break end
        local ancestorName=ancestor.GetName and ancestor:GetName()
        if not public(ancestorName) then return end
        if ancestorName and (ancestorName:match("^HUDHush") or ancestorName:match("^QuietCombat") or ancestorName:match("^GameTooltip")) then return end
        ancestor=ancestor.GetParent and ancestor:GetParent()
    end
    return name
end
local function geometry(frame)
    if not frame:IsVisible() then return end
    local alpha=frame.GetEffectiveAlpha and frame:GetEffectiveAlpha() or frame:GetAlpha()
    if not public(alpha) or alpha<=.01 then return end
    local left,bottom,width,height=frame:GetRect()
    local scale=frame:GetEffectiveScale()
    for _,v in ipairs({left,bottom,width,height,scale}) do if not public(v) then return end end
    if not left or not bottom or not width or not height or not scale or width<2 or height<2 then return end
    -- Store screen pixels, independent of each addon's UI scale.
    return left*scale,bottom*scale,width*scale,height*scale
end
function Q.PickerRefreshCache()
    cache={}
    if not EnumerateFrames then return false end
    local frame=EnumerateFrames()
    while frame do
        local ok,name=pcall(describe,frame)
        if ok and name then cache[#cache+1]={frame=frame,name=name} end
        frame=EnumerateFrames(frame)
    end
    return true
end

local friendly={SnackBarFrame="Recoup: food, drink & trays",RecoupPotionsToggle="Recoup: potion toggle",
    RecoupBuffsToggle="Recoup: buffs toggle",RecoupXPFoodWarning="Recoup: XP food reminder",
    FelCovenantStoneBar="Fel Covenant: main bar",FelCovenantDemonButton="Fel Covenant: demon button"}
local aliases={RecoupPotionThresholdHighlight="RecoupPotionsToggle",RecoupManaThresholdHighlight="RecoupPotionsToggle",
    RecoupPotionsToggleMoveOutline="RecoupPotionsToggle",RecoupBuffsToggleMoveOutline="RecoupBuffsToggle"}
function Q.CanonicalPickName(name) return aliases[name] or name end
local function selector(frame,name)
    local canonical=Q.CanonicalPickName(name)
    if canonical~=name and _G[canonical] then frame,name=_G[canonical],canonical end
    -- Built-in picks use the existing checkbox so Player also drives quiet vitals.
    for _,item in ipairs(Q.elements) do
        if _G[item[3]]==frame then return {kind="element",key=item[1],label=item[2],frame=frame} end
    end
    for _,r in ipairs(Q.records) do
        if r.hoverFrame==frame then
            for _,item in ipairs(Q.elements) do
                if r.keys[item[1]] then return {kind="element",key=item[1],label=item[2],frame=frame} end
            end
        end
    end
    return {kind="custom",key=name,label=friendly[name] or name,frame=frame}
end
function Q.PickerCandidates(x,y)
    local list,seen={},{}
    local rootScale=UIParent:GetEffectiveScale()
    local screenArea=UIParent:GetWidth()*UIParent:GetHeight()*rootScale*rootScale
    for _,entry in ipairs(cache) do
        local frame=entry.frame
        local ok,left,bottom,width,height=pcall(geometry,frame)
        if ok and left and width*height<screenArea*.65 and x>=left and x<=left+width and y>=bottom and y<=bottom+height then
            local good,level,layer=pcall(function() return frame:GetFrameLevel(),frame:GetFrameStrata() end)
            if good and public(level) and public(layer) then
                local choice=selector(frame,entry.name)
                if choice.frame~=frame then
                    local mapped,l,b,w,h=pcall(geometry,choice.frame)
                    if mapped and l then left,bottom,width,height=l,b,w,h end
                end
                choice.left,choice.bottom,choice.width,choice.height=left,bottom,width,height
                choice.level,choice.layer=level,strata[layer] or 0
                local id=choice.kind .. ":" .. choice.key
                if not seen[id] then list[#list+1]=choice; seen[id]=true end
            end
        end
    end
    table.sort(list,function(a,b)
        if a.layer~=b.layer then return a.layer>b.layer end
        if a.level~=b.level then return a.level>b.level end
        return a.width*a.height<b.width*b.height
    end)
    -- Named parents remain in the list: mouse wheel chooses whole-bar scope.
    return list
end
local function selected(choice)
    local values=choice.kind=="element" and Q.db.elements or Q.db.custom
    return values[choice.key] and true or false
end
function Q.PickerApply(choice)
    if not choice or InCombatLockdown() then return false end
    if choice.kind=="custom" and (not allowedName(choice.key) or _G[choice.key]~=choice.frame) then return false end
    local values=choice.kind=="element" and Q.db.elements or Q.db.custom
    undo[#undo+1]={kind=choice.kind,key=choice.key,previous=values[choice.key]}
    if selected(choice) then
        if choice.kind=="element" then values[choice.key]=false else values[choice.key]=nil end
        Q.Print("Removed: " .. choice.label)
    else
        values[choice.key]=true
        Q.Print("Will hide outside combat: " .. choice.label)
    end
    Q.Scan(); Q.Update()
    if Q.RefreshPicked then Q.RefreshPicked() end
    return true
end
function Q.PickerUndo()
    local change=table.remove(undo)
    if not change then return end
    local values=change.kind=="element" and Q.db.elements or Q.db.custom
    values[change.key]=change.previous
    Q.Scan(); Q.Update()
    if Q.RefreshPicked then Q.RefreshPicked() end
end
function Q.StopPicking()
    Q.picking=false
    if Q.pickShield then Q.pickShield:Hide() end
    Q.Update()
end
local function makePicker()
    -- Full-screen mouse shield consumes selection clicks. Detection uses frame
    -- geometry rather than mouse focus, so the shield never hides its target.
    local shield=CreateFrame("Button","HUDHushPickShield",UIParent)
    Q.pickShield=shield
    shield:SetAllPoints(UIParent); shield:SetFrameStrata("TOOLTIP"); shield:SetFrameLevel(200)
    shield:EnableMouse(true); shield:EnableMouseWheel(true)
    if shield.SetPropagateMouseClicks then shield:SetPropagateMouseClicks(false) end
    shield:RegisterForClicks("LeftButtonUp","RightButtonUp")
    local highlight=CreateFrame("Frame","HUDHushPickHighlight",shield,"BackdropTemplate")
    highlight:EnableMouse(false)
    highlight:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=2})
    local toolbar=CreateFrame("Frame","HUDHushPickToolbar",shield,"BackdropTemplate")
    toolbar:SetPoint("TOP",UIParent,"TOP",0,-70); toolbar:SetSize(610,96); toolbar:EnableMouse(true)
    toolbar:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12})
    toolbar:SetBackdropColor(.025,.045,.075,.98)
    local title=toolbar:CreateFontString(nil,"OVERLAY","GameFontNormal")
    title:SetPoint("TOPLEFT",16,-14); title:SetText("CLICK TO HIDE  |  Pick again to remove  |  Wheel: change scope")
    local info=toolbar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    info:SetPoint("TOPLEFT",16,-39); info:SetWidth(410); info:SetJustifyH("LEFT")
    local function button(label,x,callback)
        local b=CreateFrame("Button",nil,toolbar,"UIPanelButtonTemplate")
        b:SetPoint("TOPRIGHT",x,-52); b:SetSize(76,25); b:SetText(label); b:SetScript("OnClick",callback)
    end
    button("Done",-12,Q.StopPicking); button("Undo",-94,Q.PickerUndo)
    shield:SetScript("OnClick",function(_,mouse)
        if mouse=="RightButton" then Q.PickerUndo(); return end
        -- Refresh at the click location; never apply a stale hover target.
        local x,y=GetCursorPosition()
        local current=Q.PickerCandidates(x,y)
        local choice=candidates[index]
        for _,c in ipairs(current) do
            if choice and c.key==choice.key and c.kind==choice.kind then Q.PickerApply(c); break end
        end
    end)
    shield:SetScript("OnMouseWheel",function(_,delta)
        if #candidates>0 then index=((index-1+(delta>0 and 1 or -1))%#candidates)+1 end
    end)
    local tick,rescan=0,0
    shield:SetScript("OnUpdate",function(_,delta)
        if InCombatLockdown() then Q.StopPicking(); return end
        tick,rescan=tick+delta,rescan+delta
        if tick<.05 then return end
        tick=0
        if rescan>1 then rescan=0; Q.PickerRefreshCache() end
        local x,y=GetCursorPosition()
        candidates=Q.PickerCandidates(x,y)
        local first=candidates[1]
        local firstKey=first and first.kind .. ":" .. first.key
        if firstKey~=lastKey then index=1; lastKey=firstKey end
        if index>#candidates then index=1 end
        local choice=candidates[index]
        if choice then
            local scale=UIParent:GetEffectiveScale()
            highlight:ClearAllPoints()
            highlight:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",choice.left/scale,choice.bottom/scale)
            highlight:SetSize(choice.width/scale,choice.height/scale)
            local isOn=selected(choice)
            highlight:SetBackdropColor(isOn and .15 or .1,isOn and .9 or .65,isOn and .4 or 1,.14)
            highlight:SetBackdropBorderColor(isOn and .2 or .3,isOn and 1 or .8,isOn and .5 or 1,1)
            highlight:Show()
            info:SetText((isOn and "SELECTED: " or "ADD: ") .. choice.label .. "\nScope " .. index .. "/" .. #candidates .. "  |  Right-click: undo  |  Esc: finish")
        else
            highlight:Hide()
            info:SetText("Hover a named UI element. Empty space cannot be selected.\nRight-click: undo  |  Esc: finish")
        end
    end)
    shield:SetScript("OnHide",function() Q.picking=false; Q.Update() end)
    table.insert(UISpecialFrames,"HUDHushPickShield")
end
function Q.StartPicking()
    if InCombatLockdown() then Q.Print("Picking is available outside combat."); return false end
    if not EnumerateFrames then Q.Print("This client does not expose frame picking."); return false end
    if Q.CloseOptions then Q.CloseOptions() end
    if Q.panel then Q.panel:Hide() end
    if Q.menu then Q.menu:Hide() end
    if not Q.pickShield then makePicker() end
    undo={}; candidates={}; index=1; lastKey=nil
    Q.picking=true; Q.Update(); Q.PickerRefreshCache(); Q.pickShield:Show()
    Q.Print("Picking: click to toggle; wheel chooses a larger/smaller frame; Esc finishes.")
    return true
end
