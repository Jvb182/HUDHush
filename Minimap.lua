local _, Q = ...
local iconPath = "Interface\\AddOns\\HUDHush\\Textures\\HUDHushIcon"
local function label(parent, value, x, y, font)
    local f = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    f:SetPoint("TOPLEFT", x, y); f:SetText(value); return f
end
local function place()
    if not Q.minimap or not Minimap then return end
    local parent=Q.minimap:GetParent()
    local holder=FlareUI and FlareUI.Minimap and FlareUI.Minimap.ButtonHolder
    if parent~=Minimap and parent~=holder then return end
    local angle = math.rad(Q.db.minimapAngle or 215)
    local radius = Minimap:GetWidth() / 2 + 8
    Q.minimap:ClearAllPoints()
    Q.minimap:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

function Q.ToggleMenu()
    if Q.menu then Q.menu:SetShown(not Q.menu:IsShown()); return end
    local m = CreateFrame("Frame", "HUDHushMenu", UIParent, "BackdropTemplate")
    Q.menu = m
    m:SetSize(330,406); m:SetFrameStrata("TOOLTIP"); m:SetClampedToScreen(true); m:EnableMouse(true)
    m:SetPoint("TOPRIGHT", Q.minimap, "BOTTOMLEFT", 0, -8)
    m:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", edgeSize=14, insets={left=3,right=3,top=3,bottom=3}})
    m:SetBackdropColor(0.025, 0.045, 0.075, 0.98); m:SetBackdropBorderColor(0.3, 0.65, 0.85, 1)
    label(m, "HUD HUSH", 18, -18, "GameFontNormalLarge")
    local status = label(m, "", 18, -43)
    local rows = {}
    local function row(y, title, action)
        local b = CreateFrame("Button", nil, m)
        b:SetPoint("TOPLEFT",10,y); b:SetSize(310,29)
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        b.caption = label(b, title, 8, -8, "GameFontHighlight")
        b:SetScript("OnClick", function() action(); Q.Update(); if m.refresh then m.refresh() end end)
        rows[#rows+1] = b; return b
    end
    local pause = row(-96, "", function() Q.preview = not Q.preview end)
    local enable = row(-65, "", function() Q.ToggleEnabled() end)
    row(-127,"Pick elements on screen",function() m:Hide(); Q.StartPicking() end)
    label(m,"SETTINGS",18,-169,"GameFontNormal")
    for i,item in ipairs({{"Elements - what hides","elements"},{"General - hotkeys & fades","general"},{"Chat - rules & timing","chat"}}) do
        local key=item[2]
        row(-191-(i-1)*32,item[1].."  >",function() m:Hide(); Q.ShowOptionsTab(key) end)
    end
    label(m,"CHAT",18,-300,"GameFontNormal")
    local chat=row(-334,"",function() Q.ChatToggle() end)
    label(m,"Left-click: menu  |  Right-click: settings",18,-380)
    m.refresh = function()
        status:SetText(not Q.db.enabled and "|cffaaaabbHUD Hush is disabled|r" or Q.preview and "|cffffcc66Hiding paused|r" or "|cff80ddbbExploration UI active|r")
        pause.caption:SetText(Q.preview and "Resume automatic hiding" or "Pause hiding / reveal everything")
        enable.caption:SetText((Q.db.enabled and "|cff80ddbbON|r  " or "|cffaaaabbOFF|r  ") .. "Enable HUD Hush")
        chat.caption:SetText("Toggle chat pin (visible / hidden)")
    end
    m:SetScript("OnShow", m.refresh)
    table.insert(UISpecialFrames, "HUDHushMenu")
    m.refresh()
end

function Q.CreateMinimap()
    if Q.minimap or not Minimap then return end
    -- Minimap collectors, including FlareUI, discover ordinary minimap children.
    -- Let the collector reparent this button; never force it back onto the map.
    local b = CreateFrame("Button", "QuietCombatMinimapButton", Minimap)
    Q.minimap = b
    b.dataObject={type="launcher",text="HUD Hush",label="HUD Hush",icon=iconPath}
    b:SetIgnoreParentAlpha(true)
    b:SetSize(31,31); b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(20)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local icon = b:CreateTexture(nil,"ARTWORK")
    icon:SetSize(26,26); icon:SetPoint("CENTER",0,0); icon:SetTexture(iconPath)
    b.icon=icon
    b:SetScript("OnClick", function(_, mouse)
        if b.dragged then b.dragged = nil; return end
        if mouse == "RightButton" then if Q.menu then Q.menu:Hide() end; Q.ToggleOptions() else Q.ToggleMenu() end
    end)
    b:SetScript("OnDragStart", function(self)
        local holder=FlareUI and FlareUI.Minimap and FlareUI.Minimap.ButtonHolder
        if self:GetParent()~=Minimap and self:GetParent()~=holder then return end
        self.dragged = true
        self:SetScript("OnUpdate", function()
            local x,y = GetCursorPosition(); local mx,my = Minimap:GetCenter(); local scale = Minimap:GetEffectiveScale()
            Q.db.minimapAngle = math.deg(math.atan2(y/scale-my,x/scale-mx)); place()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT"); GameTooltip:SetText("HUD Hush",0.45,0.8,1)
        GameTooltip:AddLine("Fade selected UI outside combat.",1,1,1); GameTooltip:AddLine("Left-click: quick menu",1,1,1); GameTooltip:AddLine("Right-click: settings",1,1,1)
        GameTooltip:AddLine("Drag: move around minimap  |  /hudhush: settings",0.65,0.7,0.8); GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    place()
end
