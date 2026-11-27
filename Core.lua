local _, Q = ...
HUDHush = Q
QuietCombat = Q -- legacy API / macro compatibility
Q.version = "1.9.0"
BINDING_NAME_QUIETCOMBAT_TOGGLE="Enable / disable HUD Hush"
BINDING_NAME_QUIETCOMBAT_PEEK="Hold to peek at hidden UI"
function Q.SetPeek(down)
    Q.peeking=down and true or false
    Q.Update()
end
function Q.SetEnabled(enabled,announce)
    if not Q.db then return end
    Q.db.enabled=enabled and true or false
    Q.Update()
    if Q.enableCheckbox then Q.enableCheckbox:SetChecked(Q.db.enabled) end
    if Q.menu and Q.menu.refresh then Q.menu.refresh() end
    if Q.RefreshChatOptions then Q.RefreshChatOptions() end
    if announce then Q.Print(Q.db.enabled and "Enabled." or "Disabled; managed UI restored.") end
end
function Q.ToggleEnabled()
    if Q.db then Q.SetEnabled(not Q.db.enabled,true) end
end
Q.elements = {
    {"bar1", "Action bar 1", "MainActionBar", default = true},
    {"bar2", "Action bar 2", "MultiBarBottomLeft", default = true},
    {"bar3", "Action bar 3", "MultiBarBottomRight", default = true},
    {"bar4", "Action bar 4", "MultiBarRight", default = true},
    {"bar5", "Action bar 5", "MultiBarLeft", default = true},
    {"bar6", "Action bar 6", "MultiBar5", default = true},
    {"bar7", "Action bar 7", "MultiBar6", default = true},
    {"bar8", "Action bar 8", "MultiBar7", default = true},
    {"petbar", "Pet action bar", "PetActionBar"},
    {"stance", "Stance / shapeshift bar", "StanceBar"},
    {"player", "Player frame", "PlayerFrame", unit = "player"},
    {"target", "Target frame", "TargetFrame", unit = "target"},
    {"focus", "Focus frame", "FocusFrame", unit = "focus"},
    {"pet", "Pet frame", "PetFrame", unit = "pet"},
    {"minimap", "Minimap", "MinimapCluster"},
    {"quest", "Quest tracker", "ObjectiveTrackerFrame", module = "ObjectiveTracker"},
    {"buffs", "Buffs", "BuffFrame", aura = "buffs"},
    {"debuffs", "Debuffs", "DebuffFrame", aura = "debuffs"},
    {"bags", "Bag bar", "BagsBar"},
    {"menu", "Micro menu", "MicroMenuContainer"},
    {"essential", "Essential cooldowns", "EssentialCooldownViewer"},
    {"utility", "Utility cooldowns", "UtilityCooldownViewer"},
    {"taskboard", "Taskboard tracker", "TaskboardTracker"},
}
local records, byFrame = {}, {}
Q.records = records
local ready, elapsed, scanElapsed = false, 0, 0

function Q.Print(text)
    print("|cff75c9ffHUD Hush:|r " .. text)
end

local function accessible(value)
    return not canaccessvalue or canaccessvalue(value)
end

local function validFrame(frame)
    return frame and frame.SetAlpha and frame.GetAlpha and frame.IsShown
        and (not frame.IsForbidden or not frame:IsForbidden())
end

local function setAlpha(record, value)
    record.writing = true
    local ignore,setting=record.frame.FlareUI_IgnoreAlpha,record.frame.FlareUI_AlphaSetting
    if record.chatControlled then record.frame.FlareUI_IgnoreAlpha=true; record.frame.FlareUI_AlphaSetting=true end
    local ok = pcall(record.frame.SetAlpha, record.frame, value)
    if record.chatControlled then record.frame.FlareUI_IgnoreAlpha=ignore; record.frame.FlareUI_AlphaSetting=setting end
    record.writing = false
    if not ok and not record.warned then
        record.warned = true
        Q.Print("Cannot fade " .. record.key .. "; this frame is restricted by the client.")
    end
end
local function outputAlpha(record)
    return (record.chatControlled and record.chatForce and 1 or record.normal)*record.factor*(record.chatFactor or 1)
end

local function capture(record, value)
    -- Secret alpha values are deliberately ignored, never compared or stored.
    if accessible(value) and type(value) == "number" then record.normal = value end
end

local function attach(frame, key, hoverFrame)
    if not validFrame(frame) then return end
    local record = byFrame[frame]
    if record then
        record.keys[key] = true
        if hoverFrame then record.hoverFrame = hoverFrame end
        return record
    end
    record = {frame = frame, hoverFrame = hoverFrame or frame, key = key, keys = {[key] = true}, normal = 1, factor = 1}
    capture(record, frame:GetAlpha())
    byFrame[frame] = record
    records[#records + 1] = record
    -- A secure post-hook leaves the original method and all visibility drivers intact.
    hooksecurefunc(frame, "SetAlpha", function(_, alpha)
        if record.writing then return end
        capture(record, alpha)
        if record.factor < 1 or record.chatControlled then setAlpha(record, outputAlpha(record)) end
    end)
    return record
end
Q.TrackFrame=attach

function Q.Scan()
    local flare = _G.FlareUI
    for _, item in ipairs(Q.elements) do
        local key, frame = item[1], _G[item[3]]
        if flare then
            if item.unit and flare.UnitFrames and flare.UnitFrames.GetFadeFrame then
                frame = flare.UnitFrames:GetFadeFrame(item.unit) or frame
            elseif item.aura and flare.Auras and flare.Auras.GetFrame then
                frame = flare.Auras:GetFrame(item.aura) or frame
            elseif item.module and flare[item.module] and flare[item.module].GetFrame then
                frame = flare[item.module]:GetFrame() or frame
            end
        end
        local hoverFrame
        if item.unit and flare and flare.UnitFrames and flare.UnitFrames.GetUnitButton then
            hoverFrame = flare.UnitFrames:GetUnitButton(item.unit)
        end
        local record = attach(frame, key, hoverFrame)
        -- Style-specific visuals may ignore the holder's alpha. Track the real
        -- unit button too, and rediscover both when FlareUI replaces its frame.
        if hoverFrame and hoverFrame~=frame then attach(hoverFrame,key,hoverFrame) end
        if key == "player" then Q.playerRecord = record end
        -- Also cover Blizzard's frame if the replacement is switched off mid-session.
        attach(_G[item[3]], key)
    end
    -- Forever's end caps can ignore the action bar's alpha.
    local caps = _G.MainActionBar and _G.MainActionBar.EndCaps
    if caps then attach(caps.LeftEndCap, "bar1"); attach(caps.RightEndCap, "bar1") end
    local migrations={}
    for name,value in pairs(Q.db.custom) do
        local canonical=Q.CanonicalPickName and Q.CanonicalPickName(name) or name
        if canonical~=name then
            migrations[#migrations+1]={name,canonical,value}
        end
    end
    for _,m in ipairs(migrations) do
        if Q.db.custom[m[2]]==nil then Q.db.custom[m[2]]=m[3] end
        Q.db.custom[m[1]]=nil
    end
    for name in pairs(Q.db.custom) do attach(_G[name], "custom:" .. name) end
end

local function isSelected(record)
    for key in pairs(record.keys) do
        if key:sub(1, 7) == "custom:" then
            if Q.db.custom[key:sub(8)] then return true end
        elseif Q.db.elements[key] then return true end
    end
    return false
end

local function editing()
    local manager = _G.EditModeManagerFrame
    if manager and manager.IsEditModeActive and manager:IsEditModeActive() then return true end
    local flare = _G.FlareUI
    return flare and flare.EditPreviewing and flare.EditPreviewing() or false
end

function Q.Update()
    if not ready then return end
    local combat = InCombatLockdown()
    local now = GetTime()
    if combat then
        Q.wasInCombat=true
        Q.lastCombatEnd=nil
    elseif Q.wasInCombat then
        Q.wasInCombat=false
        Q.lastCombatEnd=now
    end
    local waiting=Q.lastCombatEnd and now<Q.lastCombatEnd+Q.db.postCombatDelay
    local hide = Q.db.enabled and not Q.preview and not Q.peeking and not combat and not waiting
        and not Q.picking and not editing() and not (Q.optionsWindow and Q.optionsWindow:IsShown())
    if Q.UpdateChat then Q.UpdateChat(now) end
    for _, record in ipairs(records) do
        local wanted = hide and not record.chatControlled and isSelected(record)
        if wanted and Q.db.hover then
            -- Include child hit rectangles without modifying protected mouse flags.
            local hit = record.hoverFrame
            local over = hit.IsMouseOver and hit:IsMouseOver() or false
            if over then record.untilTime = now + Q.db.hoverDelay end
            if record.untilTime and now < record.untilTime then wanted = false end
        end
        wanted = wanted and true or false
        if wanted ~= (record.hidden and true or false) then
            if wanted and record.factor == 1 then capture(record, record.frame:GetAlpha()) end
            record.hidden = wanted
            record.from, record.started = record.factor, now
            local duration = wanted and Q.db.fadeOut or Q.db.fadeIn
            record.duration = duration * math.abs((wanted and 0 or 1) - record.factor)
        end
        local target = wanted and 0 or 1
        -- Combat, disable, preview and editing restore immediately. Only the
        -- ordinary hover/idle transitions animate; reversing starts where it is.
        if not hide or Q.db.animation == "instant" then
            record.factor = target
        elseif record.factor ~= target then
            local duration = record.duration or 0
            local t = duration > 0 and math.min(1, (now - (record.started or now)) / duration) or 1
            if Q.db.animation == "smooth" then t = t * t * (3 - 2 * t) end
            record.factor = (record.from or record.factor) + (target - (record.from or record.factor)) * t
        end
        local output=outputAlpha(record)
        if not accessible(output) then
            record.applied=nil
            setAlpha(record,output)
        elseif record.applied ~= output then
            record.applied = output
            setAlpha(record, output)
        end
    end
    if Q.UpdateVitals then Q.UpdateVitals(hide, now) end
end

function Q.Add(name)
    if not name or not name:match("^[%a_][%w_]*$") or name == "UIParent" or name == "WorldFrame"
        or name:match("^HUDHush") or name:match("^QuietCombat") then
        Q.Print("Enter a named frame, such as PlayerFrame. Root and addon settings frames are excluded.")
        return false
    end
    if not validFrame(_G[name]) then Q.Print("No accessible frame named " .. name .. ". Load its addon first."); return false end
    Q.db.custom[name] = true
    Q.Scan(); Q.Update()
    if Q.RefreshPicked then Q.RefreshPicked() end
    Q.Print("Added " .. name .. ". /hudhush remove " .. name .. " removes it.")
    return true
end

function Q.Command(message)
    local command, arg = (message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    command = command:lower()
    if command == "show" then
        Q.preview = true; Q.Update(); Q.Print("Hiding paused for this session. /hudhush resume to resume.")
    elseif command == "resume" then
        Q.preview = false; Q.Update(); Q.Print("Combat visibility resumed.")
    elseif command == "on" or command == "off" then
        Q.SetEnabled(command=="on",true)
    elseif command == "chat" then
        if arg=="settings" then Q.ToggleChatOptions()
        elseif arg=="auto" then Q.ChatSetMode("smart")
        elseif arg=="show" then Q.ChatManual(true)
        elseif arg=="hide" then Q.ChatManual(false)
        else Q.ChatToggle() end
    elseif command == "pick" then if Q.StartPicking then Q.StartPicking() end
    elseif command == "done" then if Q.StopPicking then Q.StopPicking() end
    elseif command == "add" then Q.Add(arg)
    elseif command == "remove" then
        Q.db.custom[arg] = nil; Q.Update(); Q.Print("Removed custom frame " .. arg .. ".")
        if Q.RefreshPicked then Q.RefreshPicked() end
    elseif command == "why" then
        Q.Scan(); Q.Update()
        local reason
        if not Q.db.elements.player then reason="Player frame is unchecked on Elements"
        elseif not Q.db.enabled then reason="HUD Hush is disabled"
        elseif InCombatLockdown() then reason="you are in combat"
        elseif Q.preview or Q.peeking or Q.picking then reason="a reveal or picker is active"
        elseif editing() or (Q.optionsWindow and Q.optionsWindow:IsShown()) then reason="settings or Edit Mode is open"
        elseif Q.lastCombatEnd and GetTime()<Q.lastCombatEnd+Q.db.postCombatDelay then reason="the after-combat delay is running"
        elseif Q.playerRecord and Q.playerRecord.factor>0 then reason="mouseover linger or the hide fade is active" end
        Q.Print(reason and ("Player frame stays visible: "..reason..".") or "Player frame is set to hide; move the pointer away and let the fade finish.")
    elseif command == "status" then
        Q.Scan()
        Q.Print("v" .. Q.version .. "; " .. (Q.db.enabled and "enabled" or "disabled") .. "; " .. #records .. " frames found.")
        for _, item in ipairs(Q.elements) do
            local found = false
            for _, r in ipairs(records) do if r.keys[item[1]] then found = true; break end end
            Q.Print(item[1] .. ": " .. (Q.db.elements[item[1]] and "selected" or "off") .. (found and " / found" or " / not loaded"))
        end
        for name in pairs(Q.db.custom) do Q.Print("custom: " .. name) end
    elseif command == "help" then
        Q.Print("/hudhush settings | pick | done | show | resume | on | off | status | add FrameName | remove FrameName")
    else
        if Q.ToggleOptions then Q.ToggleOptions() end
    end
end

local events = CreateFrame("Frame")
Q.events = events
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == "HUDHush" then
        if type(HUDHushDB)~="table" then
            -- The legacy loader reads the original SavedVariables file after
            -- WoW saves the running session on exit. It contains no UI code.
            if type(QuietCombatDB)~="table" then
                local loader=C_AddOns and C_AddOns.LoadAddOn or LoadAddOn
                if loader then pcall(loader,"QuietCombat") end
            end
            HUDHushDB=type(QuietCombatDB)=="table" and QuietCombatDB or {}
        end
        Q.db=HUDHushDB
        if Q.db.enabled == nil then Q.db.enabled = true end
        if Q.db.hover == nil then Q.db.hover = true end
        if Q.db.quietHUD == nil then Q.db.quietHUD = true end
        if Q.db.animation ~= "instant" and Q.db.animation ~= "linear" and Q.db.animation ~= "smooth" then Q.db.animation = "smooth" end
        Q.db.fadeIn = math.max(0, math.min(1, tonumber(Q.db.fadeIn) or 0.12))
        Q.db.fadeOut = math.max(0, math.min(1, tonumber(Q.db.fadeOut) or 0.18))
        Q.db.hoverDelay = math.max(0, math.min(2, tonumber(Q.db.hoverDelay) or 0.2))
        Q.db.postCombatDelay=math.floor(math.max(0,math.min(180,tonumber(Q.db.postCombatDelay) or 0)))
        if Q.InitChat then Q.InitChat() end
        if type(Q.db.elements) ~= "table" then Q.db.elements = {} end
        if type(Q.db.custom) ~= "table" then Q.db.custom = {} end
        for _, item in ipairs(Q.elements) do
            if Q.db.elements[item[1]] == nil then Q.db.elements[item[1]] = item.default == true end
        end
        ready = true
        SLASH_QUIETCOMBAT1 = "/qc"
        SLASH_QUIETCOMBAT2 = "/quietcombat"
        SLASH_QUIETCOMBAT3 = "/quiet"
        SLASH_HUDHUSH1 = "/hudhush"
        SlashCmdList.HUDHUSH=Q.Command
        SlashCmdList.QUIETCOMBAT = Q.Command
    elseif ready then
        if event=="PLAYER_ENTERING_WORLD" then Q.peeking=false end
        if event == "PLAYER_REGEN_DISABLED" and Q.picking and Q.StopPicking then Q.StopPicking() end
        Q.Scan(); Q.Update()
        if event == "PLAYER_LOGIN" then
            if Q.CreateMinimap then Q.CreateMinimap() end
            Q.Print("Ready. Click the minimap button for the menu, or /hudhush for settings.")
        end
    end
end)
events:SetScript("OnUpdate", function(_, delta)
    if not ready then return end
    elapsed, scanElapsed = elapsed + delta, scanElapsed + delta
    if scanElapsed >= 2 then scanElapsed = 0; Q.Scan() end
    if elapsed >= 0.016 then elapsed = 0; Q.Update() end
end)
