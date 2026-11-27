local _, Q = ...

local function text(parent, label, x, y, width, font)
    local region = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    region:SetPoint("TOPLEFT", x, y)
    region:SetWidth(width)
    region:SetJustifyH("LEFT")
    region:SetText(label)
    region:SetTextColor(.9,.94,.97)
    return region
end

function Q.StyleButton(b)
    b.hushStyled=true
    b:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    local caption=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    caption:SetPoint("LEFT",8,0); caption:SetPoint("RIGHT",-8,0)
    caption:SetJustifyH("CENTER"); caption:SetWordWrap(false); caption:SetTextColor(.9,.94,.97)
    b:SetFontString(caption)
    local function paint()
        if b.selected then
            b:SetBackdropColor(.11,.27,.27,1); b:SetBackdropBorderColor(.35,.77,.67,1)
        elseif b.hovered then
            b:SetBackdropColor(.16,.23,.31,1); b:SetBackdropBorderColor(.4,.57,.65,1)
        else b:SetBackdropColor(.105,.15,.205,1); b:SetBackdropBorderColor(.2,.29,.37,1) end
    end
    b.SetSelected=function(self,value) self.selected=value and true or false; paint() end
    b:SetScript("OnEnter",function(self)
        self.hovered=true; paint()
        if self.tipTitle then
            GameTooltip:SetOwner(self,"ANCHOR_TOP"); GameTooltip:SetText(self.tipTitle)
            GameTooltip:AddLine(self.tipText,1,1,1,true); GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave",function(self) self.hovered=false; paint(); GameTooltip:Hide() end)
    if b.SetDisabledFontObject and GameFontDisableSmall then b:SetDisabledFontObject(GameFontDisableSmall) end
    paint(); return b
end
function Q.MakeButton(parent,title,x,y,width,height,fn)
    local b=Q.StyleButton(CreateFrame("Button",nil,parent,"BackdropTemplate"))
    b:SetPoint("TOPLEFT",x,y); b:SetSize(width,height or 28); b:SetText(title)
    if fn then b:SetScript("OnClick",fn) end
    return b
end
function Q.AddTooltip(frame,title,description)
    frame.tipTitle,frame.tipText=title,description
    if not frame.hushStyled then
        frame:SetScript("OnEnter",function(self)
            GameTooltip:SetOwner(self,"ANCHOR_TOP"); GameTooltip:SetText(title)
            GameTooltip:AddLine(description,1,1,1,true); GameTooltip:Show()
        end)
        frame:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
end
local function card(parent,x,y,width,height)
    local border=parent:CreateTexture(nil,"BACKGROUND",nil,0)
    border:SetPoint("TOPLEFT",x,y); border:SetSize(width,height); border:SetColorTexture(.17,.23,.29,1)
    local fill=parent:CreateTexture(nil,"BACKGROUND",nil,1)
    fill:SetPoint("TOPLEFT",x+1,y-1); fill:SetSize(width-2,height-2); fill:SetColorTexture(.067,.095,.13,1)
end
local function heading(parent,label,x,y,width)
    local f=text(parent,label,x,y,width or 260,"GameFontNormal")
    f:SetTextColor(.48,.8,.72); return f
end
local function hint(parent,label,x,y,width)
    local f=text(parent,label,x,y,width); f:SetTextColor(.57,.65,.72); return f
end

local function check(parent, label, y, read, write)
    local button = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    button:SetPoint("TOPLEFT", 4, y)
    button:SetSize(26, 26)
    text(button, label, 30, -6, 380)
    button:SetChecked(read())
    button:SetScript("OnShow", function(self) self:SetChecked(read()) end)
    button:SetScript("OnClick", function(self) write(self:GetChecked() and true or false); Q.Update() end)
    return button
end

Q.presets = {
    {"Instant", "instant", 0, 0, 0.2},
    {"Quick", "smooth", 0.12, 0.18, 0.2},
    {"Soft", "smooth", 0.22, 0.35, 0.3},
    {"Linear", "linear", 0.15, 0.2, 0.2},
}
function Q.SetPreset(index)
    local p = Q.presets[index]
    Q.db.animation, Q.db.fadeIn, Q.db.fadeOut, Q.db.hoverDelay = p[2], p[3], p[4], p[5]
    if Q.RefreshAnimation then Q.RefreshAnimation() end
    Q.Update()
end

local function slider(parent, label, key, x, y, maximum, step, width)
    local s = CreateFrame("Slider", nil, parent)
    s:SetPoint("TOPLEFT", x, y); s:SetSize(width or 195, 12)
    s:SetOrientation("HORIZONTAL"); s:SetMinMaxValues(0, maximum)
    s:SetValueStep(step or 0.01); s:SetObeyStepOnDrag(true)
    local track = s:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT",0,0); track:SetPoint("RIGHT",0,0); track:SetHeight(4); track:SetColorTexture(.18,.25,.32,1)
    s:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    if s.GetThumbTexture then local thumb=s:GetThumbTexture(); thumb:SetSize(9,14); thumb:SetVertexColor(.42,.78,.69,1) end
    local caption = text(parent, "", x, y + 20, width or 210)
    local function showValue(value) caption:SetText(label .. string.format(step==1 and "  %.0fs" or "  %.2fs",value)) end
    s:SetScript("OnValueChanged", function(_, value)
        Q.db[key] = value
        if not s.refreshing and (key=="fadeIn" or key=="fadeOut") and value > 0 and Q.db.animation == "instant" then Q.db.animation = "smooth" end
        showValue(value)
        if not s.refreshing and Q.RefreshAnimation then Q.RefreshAnimation() end
    end)
    s.refresh = function()
        s.refreshing = true; s:SetValue(Q.db[key]); s.refreshing = false
        showValue(Q.db[key])
    end
    s.refresh()
    return s
end

function Q.CreateBindingControl(parent,config)
    local action=config.action
    local function label(value,x,y,width) return text(parent,value,x,y,width) end
    local b=Q.StyleButton(CreateFrame("Button","HUDHush"..config.name.."Binding",parent,"BackdropTemplate"))
    b:SetPoint("TOPLEFT",config.x or 20,config.y); b:SetSize(config.width or 320,28); b:EnableKeyboard(false)
    local clear=Q.StyleButton(CreateFrame("Button","HUDHushClear"..config.name.."Binding",parent,"BackdropTemplate"))
    clear:SetPoint("TOPLEFT",config.clearX or 355,config.y); clear:SetSize(config.clearWidth or 145,28); clear:SetText(config.clearLabel or "Clear binding")
    local help=config.feedback or label("",20,config.y-40,config.helpWidth or 510)
    local function refresh()
        local first,second=GetBindingKey(action)
        b:SetText(first and (first..(second and " / "..second or "")) or "Not bound")
        b.tipTitle=config.name.." binding"
        b.tipText=(first and (first..(second and " / "..second or "")) or "Not bound").."\nClick to change. Escape cancels capture."
    end
    local function stop(message)
        if Q.bindingCapture==b then Q.bindingCapture=nil end
        b.waiting=false; b.pending=nil; b:EnableKeyboard(false)
        Q.SetPeek(false); refresh()
        help:SetText(message or config.helpMessage or "Click the binding to change it. Saved to your current WoW binding profile.")
    end
    local function save(key)
        if InCombatLockdown() then stop("Bindings can be changed after combat."); return end
        local first,second=GetBindingKey(action)
        -- Assign first so a rejected key never clears an existing working bind.
        if key and not SetBinding(key,action) then
            stop("That key could not be assigned. Your previous binding is unchanged."); return
        end
        if first and first~=key then SetBinding(first) end
        if second and second~=key then SetBinding(second) end
        SaveBindings(GetCurrentBindingSet())
        stop(key and (config.savedMessage or "Binding saved.") or "Binding cleared.")
    end
    b.StopCapture=stop
    b:SetScript("OnClick",function()
        if b.waiting then stop(); return end
        if InCombatLockdown() then stop("Bindings can be changed after combat."); return end
        if Q.bindingCapture and Q.bindingCapture~=b then Q.bindingCapture.StopCapture() end
        Q.bindingCapture=b
        Q.SetPeek(false); b.waiting=true; b.pending=nil
        b:SetText("Press a key...")
        help:SetText("Shift, Ctrl and Alt combinations are supported. Escape cancels.")
        b:SetPropagateKeyboardInput(false); b:EnableKeyboard(true)
    end)
    local modifiers={LSHIFT=true,RSHIFT=true,LCTRL=true,RCTRL=true,LALT=true,RALT=true,SHIFT=true,CTRL=true,ALT=true}
    b:SetScript("OnKeyDown",function(_,key)
        if not b.waiting then return end
        if InCombatLockdown() then stop("Binding capture cancelled: combat started."); return end
        if key=="ESCAPE" then stop("Binding unchanged."); return end
        if modifiers[key] then return end
        local combo=(IsAltKeyDown() and "ALT-" or "")..(IsControlKeyDown() and "CTRL-" or "")..(IsShiftKeyDown() and "SHIFT-" or "")..key
        local taken=GetBindingAction(combo)
        if taken and taken~="" and taken~=action and (b.pending~=combo or not b.pendingReleased) then
            b.pending=combo; b.pendingKey=key; b.pendingReleased=false
            local name=GetBindingName and GetBindingName(taken) or taken
            help:SetText(combo.." is assigned to "..(name or taken)..".\nPress it again to replace that binding, or Esc to cancel.")
            return
        end
        save(combo)
    end)
    b:SetScript("OnKeyUp",function(_,key)
        if b.waiting and b.pendingKey==key then b.pendingReleased=true end
    end)
    b:RegisterEvent("UPDATE_BINDINGS"); b:RegisterEvent("PLAYER_REGEN_DISABLED")
    b:SetScript("OnEvent",function(_,event)
        if event=="PLAYER_REGEN_DISABLED" and b.waiting then stop("Binding capture cancelled: combat started.")
        elseif not b.waiting then refresh() end
    end)
    b:SetScript("OnShow",function() if not b.waiting then refresh() end end)
    b:SetScript("OnHide",function() stop() end)
    clear:SetScript("OnClick",function() save(nil) end)
    stop()
end

function Q.CloseOptions()
    if Q.optionsWindow then Q.optionsWindow:Hide() end
end
function Q.EnsureOptionsWindow()
    if Q.optionsWindow then return Q.optionsWindow end
    local root=CreateFrame("Frame","HUDHushSettings",UIParent,"BackdropTemplate")
    Q.optionsWindow=root
    root:SetSize(640,720); root:SetPoint("CENTER"); root:SetFrameStrata("DIALOG"); root:SetClampedToScreen(true)
    root:EnableMouse(true); root:SetMovable(true); root:RegisterForDrag("LeftButton")
    root:SetScript("OnDragStart",root.StartMoving); root:SetScript("OnDragStop",root.StopMovingOrSizing)
    root:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=14,insets={left=4,right=4,top=4,bottom=4}})
    root:SetBackdropColor(.035,.05,.07,.99); root:SetBackdropBorderColor(.2,.29,.36,1)
    root:SetScript("OnShow",function(self)
        if self.SetScale and UIParent.GetHeight then
            self:SetScale(math.max(.25,math.min(1,(UIParent:GetHeight()-24)/720,(UIParent:GetWidth()-24)/640)))
        end
    end)
    text(root,"HUD Hush",22,-20,450,"GameFontNormalLarge")
    hint(root,"YOUR WORLD, LESS UI",22,-45,380)
    local preview=hint(root,"UI PREVIEW",500,-27,108)
    Q.MakeButton(root,"x",596,-16,26,26,Q.CloseOptions)
    Q.optionTabs={}
    for i,entry in ipairs({{"general","General"},{"elements","Elements"},{"chat","Chat"}}) do
        local key=entry[1]
        local b=Q.MakeButton(root,entry[2],20+(i-1)*202,-70,196,28)
        b:SetScript("OnClick",function() Q.ShowOptionsTab(key) end)
        Q.optionTabs[key]={button=b,title=entry[2]}
    end
    root:Hide()
    root:SetScript("OnHide",function()
        if Q.panel then Q.panel:Hide() end
        if Q.chatPanel then Q.chatPanel:Hide() end
        if Q.generalPanel then Q.generalPanel:Hide() end
        Q.Update()
    end)
    table.insert(UISpecialFrames,"HUDHushSettings")
    return root
end
function Q.ShowOptionsTab(key)
    local root=Q.EnsureOptionsWindow()
    key=(key=="chat" or key=="elements") and key or "general"
    if key=="general" and not Q.generalPanel then Q.BuildGeneralOptions(root) end
    if key=="chat" and not Q.chatPanel then Q.BuildChatOptions(root) end
    if key=="elements" and not Q.panel then Q.BuildElementsOptions(root) end
    Q.db.optionsTab=key
    if Q.panel then Q.panel:SetShown(key=="elements") end
    if Q.chatPanel then Q.chatPanel:SetShown(key=="chat") end
    if Q.generalPanel then Q.generalPanel:SetShown(key=="general") end
    root:Show()
    for tab,entry in pairs(Q.optionTabs) do entry.button:SetText(entry.title); entry.button:SetSelected(tab==key) end
    Q.Update()
end
function Q.ToggleOptions()
    if Q.optionsWindow and Q.optionsWindow:IsShown() then Q.CloseOptions()
    else Q.ShowOptionsTab(Q.db.optionsTab or "general") end
end
function Q.BuildGeneralOptions(parent)
    local panel=CreateFrame("Frame","HUDHushGeneralOptions",parent)
    Q.generalPanel=panel; Q.generalContent=panel
    panel:SetSize(600,570); panel:SetPoint("TOPLEFT",parent,"TOPLEFT",20,-112); panel:EnableMouse(true)
    card(panel,0,0,600,56)
    Q.enableCheckbox=check(panel,"Enable HUD Hush",-14,function() return Q.db.enabled end,function(v) Q.SetEnabled(v) end)
    Q.enableCheckbox:SetPoint("TOPLEFT",16,-14)
    Q.MakeButton(panel,"Choose what hides",400,-14,180,28,function() Q.ShowOptionsTab("elements") end)

    card(panel,0,-72,600,178)
    heading(panel,"Shortcuts",16,-88,568)
    text(panel,"Toggle HUD Hush",18,-123,250)
    hint(panel,"Switch hiding on or off",18,-142,250)
    text(panel,"Hold to peek",18,-178,250)
    hint(panel,"Reveal UI while the key is held",18,-197,250)
    local feedback=hint(panel,"",16,-221,568)
    local common="Click a key to rebind. Esc cancels. Shift, Ctrl and Alt are supported."
    Q.CreateBindingControl(panel,{action="QUIETCOMBAT_TOGGLE",name="Toggle",x=300,y=-116,width=210,
        clearX=520,clearWidth=64,clearLabel="Clear",feedback=feedback,helpMessage=common,
        savedMessage="Toggle key saved."})
    Q.CreateBindingControl(panel,{action="QUIETCOMBAT_PEEK",name="Peek",x=300,y=-171,width=210,
        clearX=520,clearWidth=64,clearLabel="Clear",feedback=feedback,helpMessage=common,
        savedMessage="Peek key saved."})

    card(panel,0,-266,292,188); card(panel,308,-266,292,188)
    heading(panel,"Visibility",16,-282)
    local hover=check(panel,"Reveal on hover",-308,function() return Q.db.hover end,function(v) Q.db.hover=v end)
    hover:SetPoint("TOPLEFT",16,-308)
    Q.AddTooltip(hover,"Reveal on hover","Show hidden elements while your pointer is over them.")
    local afterCombat=slider(panel,"After combat","postCombatDelay",16,-376,180,1,260)
    local delay=slider(panel,"Hover linger","hoverDelay",16,-427,2,nil,260)
    Q.AddTooltip(afterCombat,"After combat","Wait 0-180 seconds after a fight before hiding selected elements.")
    Q.AddTooltip(delay,"Hover linger","Keep an element visible briefly after your pointer leaves it.")
    heading(panel,"Fades",324,-282)
    local presetButtons={}
    for i,preset in ipairs(Q.presets) do
        local index=i
        presetButtons[i]=Q.MakeButton(panel,preset[1],324+(i-1)*66,-309,60,25,function() Q.SetPreset(index) end)
    end
    local show=slider(panel,"Fade in","fadeIn",324,-376,1,nil,260)
    local hide=slider(panel,"Fade out","fadeOut",324,-427,1,nil,260)
    Q.RefreshAnimation=function()
        show.refresh(); hide.refresh(); delay.refresh(); afterCombat.refresh()
        for i,preset in ipairs(Q.presets) do
            presetButtons[i]:SetSelected(Q.db.animation==preset[2] and math.abs(Q.db.fadeIn-preset[3])<.001 and math.abs(Q.db.fadeOut-preset[4])<.001)
        end
    end
    Q.RefreshAnimation()
    card(panel,0,-470,600,66)
    Q.vitalsCheckbox=check(panel,"Compact health & mana display",-483,function() return Q.db.quietHUD end,function(v) Q.db.quietHUD=v end)
    Q.vitalsCheckbox:SetPoint("TOPLEFT",16,-483)
    hint(panel,"Shown while your player frame is hidden. Drag it to move.",48,-512,536)
    Q.AddTooltip(Q.vitalsCheckbox,"Compact vitals","Select Player frame on Elements to use this display. Resource values never force the full frame to show.")
    hint(panel,"Changes save automatically.",0,-554,250)
    hint(panel,"Managed UI stays visible while settings are open.",278,-554,322)
    panel:SetScript("OnShow",function() Q.RefreshAnimation(); Q.Update() end)
    panel:SetScript("OnHide",function() Q.Update() end)
    panel:Hide()
end
function Q.BuildElementsOptions(parent)
    local panel=CreateFrame("Frame","HUDHushOptions",parent)
    Q.panel=panel
    panel:SetSize(600,570); panel:SetPoint("TOPLEFT",parent,"TOPLEFT",20,-112); panel:EnableMouse(true)
    text(panel,"Elements",0,0,390,"GameFontNormalLarge")
    hint(panel,"Checked items hide between fights. Timing and hotkeys are under General.",0,-29,570)
    
    local pickButton=Q.MakeButton(panel,"Pick on screen",420,0,180,28)
    pickButton:SetScript("OnClick",function() Q.StartPicking() end)
    local scroll = CreateFrame("ScrollFrame", "HUDHushScroll", panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",0,-70); scroll:SetPoint("BOTTOMRIGHT",-26,82)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(420, #Q.elements * 28 + 4)
    scroll:SetScrollChild(content)
    for i, item in ipairs(Q.elements) do
        local key = item[1]
        check(content, item[2], -(i - 1) * 28, function() return Q.db.elements[key] end, function(v) Q.db.elements[key] = v end)
    end
    local pickedRows={}
    Q.RefreshPicked=function()
        for _,row in pairs(pickedRows) do row:Hide() end
        local names={}; for name in pairs(Q.db.custom) do names[#names+1]=name end; table.sort(names)
        local start=#Q.elements*28+12
        for i,name in ipairs(names) do
            local frameName=name
            local label="Picked: " .. (#name>39 and name:sub(1,36).."..." or name)
            local row=pickedRows[frameName]
            if not row then
                row=check(content,label,0,function() return Q.db.custom[frameName] end,
                    function(v) Q.db.custom[frameName]=v end)
                pickedRows[frameName]=row
                local remove=Q.StyleButton(CreateFrame("Button",nil,row,"BackdropTemplate"))
                remove:SetSize(24,22); remove:SetPoint("LEFT",row,"LEFT",374,0); remove:SetText("X")
                remove:SetScript("OnClick",function() Q.Command("remove " .. frameName) end)
            end
            row:SetPoint("TOPLEFT",4,-start-(i-1)*28); row:SetChecked(Q.db.custom[frameName]); row:Show()
        end
        content:SetHeight(start+#names*28+12)
    end
    Q.RefreshPicked()
    hint(panel,"Add a frame by name",0,-506,570)
    local edit = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
    edit:SetSize(460,25); edit:SetPoint("TOPLEFT",6,-532); edit:SetAutoFocus(false)
    edit:SetMaxLetters(120)
    local function add() if Q.Add(edit:GetText()) then edit:SetText(""); edit:ClearFocus() end end
    edit:SetScript("OnEnterPressed", add)
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local addButton = Q.StyleButton(CreateFrame("Button", nil, panel, "BackdropTemplate"))
    addButton:SetSize(100,25); addButton:SetPoint("LEFT",edit,"RIGHT",12,0); addButton:SetText("Add frame")
    addButton:SetScript("OnClick", add)
    Q.AddTooltip(edit,"Frame name","Use /fstack to identify a named frame, or use Pick on screen.")
    panel:SetScript("OnShow", function() Q.RefreshPicked(); Q.Update() end)
    panel:SetScript("OnHide", function() Q.Update() end)
    panel:Hide()
end
