local _, Q = ...
local function createHUD()
    local f = CreateFrame("Frame", "HUDHushHUD", UIParent, "BackdropTemplate")
    Q.hud = f
    f:SetSize(180, 36); f:SetFrameStrata("LOW"); f:SetClampedToScreen(true)
    f:SetPoint("CENTER", UIParent, "CENTER", Q.db.hudX or 0, Q.db.hudY or -185)
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", edgeSize=10,insets={left=2,right=2,top=2,bottom=2}})
    f:SetBackdropColor(0.02,0.035,0.055,0.78); f:SetBackdropBorderColor(0.18,0.28,0.38,0.8)
    f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local x,y = self:GetCenter(); local cx,cy = UIParent:GetCenter()
        Q.db.hudX, Q.db.hudY = x-cx, y-cy
    end)
    f.health = f:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    f.health:SetPoint("LEFT",10,0); f.health:SetTextColor(0.4,0.94,0.62)
    f.mana = f:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    f.mana:SetPoint("RIGHT",-10,0); f.mana:SetTextColor(0.4,0.73,1)
    f:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP"); GameTooltip:SetText("HUD Hush vitals")
        GameTooltip:AddLine("Health and mana outside combat. Drag to move.",1,1,1); GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return f
end
local function percent(label, prefix, current, maximum)
    if (not canaccessvalue or (canaccessvalue(current) and canaccessvalue(maximum))) and maximum > 0 then
        label:SetFormattedText(prefix .. " %.0f%%", current / maximum * 100)
    else label:SetText(prefix .. " --") end
end
function Q.UpdateVitals(hide, now)
    local opacity = 0
    if hide and Q.db.quietHUD and Q.db.elements.player then
        if Q.playerRecord then opacity = 1-Q.playerRecord.factor end
    end
    if opacity<=0 then if Q.hud then Q.hud:Hide() end; return end
    local f = Q.hud or createHUD()
    f:Show(); f:SetAlpha(opacity)
    if not f.nextUpdate or now >= f.nextUpdate then
        f.nextUpdate = now + 0.15
        -- Pass modern secret percentages directly to the font API, never branch
        -- on or perform arithmetic with them. Fallback only uses accessible data.
        local curve = CurveConstants and CurveConstants.ScaleTo100
        if UnitHealthPercent and curve then
            f.health:SetFormattedText("HP %.0f%%", UnitHealthPercent("player", true, curve))
        else percent(f.health,"HP",UnitHealth("player"),UnitHealthMax("player")) end
        local mana = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
        if UnitPowerPercent and curve then
            f.mana:SetFormattedText("MP %.0f%%", UnitPowerPercent("player", mana, false, curve))
        else percent(f.mana,"MP",UnitPower("player",mana),UnitPowerMax("player",mana)) end
    end
end
