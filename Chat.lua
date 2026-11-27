local _,Q=...
BINDING_HEADER_QUIETCOMBAT="HUD Hush"
BINDING_NAME_QUIETCOMBAT_CHAT="Toggle entire chat window"
Q.chatState={factor=1,target=1,untilTime=0,unread=0,records={},windows={},nextScan=0}
local S=Q.chatState
Q.chatTriggers={
    {"guild","Guild messages",true},{"officer","Officer messages",false},
    {"whisper","Whispers (including Battle.net)",true},{"party","Party messages",false},
    {"raid","Raid messages and warnings",false},{"instance","Instance group messages",false},
    {"say","Say / local speech",false},{"yell","Yells",false},{"emote","Player emotes",false},
    {"channel","Public / custom channels",false},{"system","System messages",false},
    {"loot","Loot and money",false},{"outgoing","Your outgoing whispers",false},
}
local groups={CHAT_MSG_GUILD="guild",CHAT_MSG_GUILD_DISCORD="guild",CHAT_MSG_OFFICER="officer",
    CHAT_MSG_WHISPER="whisper",CHAT_MSG_BN_WHISPER="whisper",CHAT_MSG_PARTY="party",CHAT_MSG_PARTY_LEADER="party",
    CHAT_MSG_RAID="raid",CHAT_MSG_RAID_LEADER="raid",CHAT_MSG_RAID_WARNING="raid",
    CHAT_MSG_INSTANCE_CHAT="instance",CHAT_MSG_INSTANCE_CHAT_LEADER="instance",CHAT_MSG_SAY="say",CHAT_MSG_YELL="yell",
    CHAT_MSG_EMOTE="emote",CHAT_MSG_TEXT_EMOTE="emote",CHAT_MSG_CHANNEL="channel",CHAT_MSG_COMMUNITIES_CHANNEL="channel",
    CHAT_MSG_SYSTEM="system",CHAT_MSG_LOOT="loot",CHAT_MSG_MONEY="loot",
    CHAT_MSG_WHISPER_INFORM="outgoing",CHAT_MSG_BN_WHISPER_INFORM="outgoing"}
local function clamp(v,default,min,max) return math.max(min,math.min(max,tonumber(v) or default)) end
function Q.InitChat()
    local c=type(Q.db.chat)=="table" and Q.db.chat or {}; Q.db.chat=c
    local defaults={enabled=false,nativeVisibility=false,mode="smart",scope="all",combatLog=true,hover=true,typing=true,
        showInCombat=false,showTab=true,duration=12,fadeIn=.12,fadeOut=.25,hoverDelay=.5,
        hiddenOpacity=0,shownOpacity=1,curve="smooth",channelIDs=""}
    for k,v in pairs(defaults) do if c[k]==nil then c[k]=v end end
    -- Rules apply in and out of combat by default. Migrate the old automatic
    -- combat reveal once; future explicit choices remain untouched.
    if c.combatPolicyVersion~=1 then c.showInCombat=false; c.combatPolicyVersion=1 end
    if c.mode~="always" and c.mode~="smart" and c.mode~="hidden" then c.mode="smart" end
    if c.scope~="all" and c.scope~="main" and c.scope~="docked" then c.scope="all" end
    if c.curve~="smooth" and c.curve~="linear" and c.curve~="instant" then c.curve="smooth" end
    c.duration=clamp(c.duration,12,1,120); c.fadeIn=clamp(c.fadeIn,.12,0,2); c.fadeOut=clamp(c.fadeOut,.25,0,2)
    c.hoverDelay=clamp(c.hoverDelay,.5,0,5); c.hiddenOpacity=clamp(c.hiddenOpacity,0,0,1); c.shownOpacity=clamp(c.shownOpacity,1,.1,1)
    c.hiddenOpacity=math.min(c.hiddenOpacity,c.shownOpacity)
    c.triggers=type(c.triggers)=="table" and c.triggers or {}
    for _,t in ipairs(Q.chatTriggers) do if c.triggers[t[1]]==nil then c.triggers[t[1]]=t[3] end end
end
local function public(v) return not canaccessvalue or canaccessvalue(v) end
local function eligible(frame)
    return frame and frame.SetAlpha and frame.GetAlpha and (not frame.IsForbidden or not frame:IsForbidden())
end
function Q.ScanChat()
    local c=Q.db.chat
    for _,r in ipairs(S.records) do r.chatControlled=false; r.chatFactor=1 end
    S.records={}; S.windows={}
    if not c.enabled or c.nativeVisibility then return end
    local seen={}
    local function add(frame,force)
        if not eligible(frame) or seen[frame] then return end
        -- Inherited children already fade with their controlled parent. Track
        -- detached skins and children that explicitly ignore parent alpha.
        local parent=frame.GetParent and frame:GetParent()
        local ignores=frame.IsIgnoringParentAlpha and frame:IsIgnoringParentAlpha()
        if public(ignores) and not ignores then
            for _=1,30 do
                if not parent then break end
                if seen[parent] then return end
                parent=parent.GetParent and parent:GetParent()
            end
        end
        local r=Q.TrackFrame(frame,"_chat")
        if r then r.chatControlled=true; r.chatForce=force; r.chatFactor=S.factor; S.records[#S.records+1]=r; seen[frame]=true end
    end
    for i=1,50 do
        local name="ChatFrame"..i; local cf=_G[name]
        if eligible(cf) and (i~=2 or c.combatLog) then
            local docked=public(cf.isDocked) and cf.isDocked
            if c.scope=="all" or i==1 or (c.scope=="docked" and docked) then
                S.windows[#S.windows+1]=cf
                add(cf,true)
                add(cf.FlareUI_Skin); add(cf.FlareUI_TabBar)
                add(cf.FontStringContainer)
                for _,suffix in ipairs({"Tab","ButtonFrame","EditBox","ScrollBar","Background","ResizeButton"}) do add(_G[name..suffix]) end
                add(cf.editBox); add(cf.ScrollBar); add(cf.ScrollToBottomButton)
            end
        end
    end
    if c.scope~="main" then
        for _,name in ipairs({"GeneralDockManager","ChatFrameMenuButton","ChatFrameChannelButton","QuickJoinToastButton","ChatAlertFrame"}) do add(_G[name]) end
    end
    if c.scope=="all" and FlareUI and FlareUI.Chat and FlareUI.Chat.headerFrames then
        for frame in pairs(FlareUI.Chat.headerFrames) do add(frame) end
    end
end
function Q.ChatMessage(event,...)
    if not Q.db or not Q.db.chat then return end
    local c=Q.db.chat; local group=groups[event]
    if not Q.db.enabled or not c.enabled or c.nativeVisibility or c.mode~="smart" or not group or not c.triggers[group] or S.manual==false then return end
    if group=="channel" and type(c.channelIDs)=="string" and c.channelIDs:find("%d") then
        local number=select(8,...)
        if not public(number) then return end
        local found=false
        for id in c.channelIDs:gmatch("%d+") do if tonumber(id)==number then found=true; break end end
        if not found then return end
    end
    S.untilTime=GetTime()+c.duration
    if S.factor<=c.hiddenOpacity+.01 then S.unread=S.unread+1 end
    -- Deliberately do not inspect or retain message text or sender data.
    Q.Update()
end
function Q.ChatSetMode(mode)
    Q.db.chat.enabled=true; Q.db.chat.nativeVisibility=false; Q.db.chat.mode=mode; S.manual=nil; S.previewUntil=nil; S.untilTime=0; S.nextScan=0
    Q.Update(); if Q.RefreshChatOptions then Q.RefreshChatOptions() end
end
function Q.ChatUnpin()
    if S.manual==nil or not Q.db.enabled or not Q.db.chat.enabled or Q.db.chat.nativeVisibility then return end
    S.manual=nil
    Q.Update()
    if Q.RefreshChatOptions then Q.RefreshChatOptions() end
end
function Q.ChatManual(show)
    Q.db.chat.enabled=true; Q.db.chat.nativeVisibility=false; S.manual=show; S.previewUntil=nil; S.untilTime=0; S.nextScan=0
    Q.Update()
end
function Q.ChatPreview()
    Q.db.chat.enabled=true; Q.db.chat.nativeVisibility=false
    S.previewUntil=GetTime()+Q.db.chat.duration; S.nextScan=0
    Q.Update()
end
function Q.ChatToggle() Q.ChatManual(not (S.target>Q.db.chat.hiddenOpacity+.01)) end
local function mouse(frame) return frame and frame.IsShown and frame:IsShown() and frame.IsMouseOver and frame:IsMouseOver() end
local function createTab()
    local b=CreateFrame("Button","HUDHushChatTab",UIParent,"UIPanelButtonTemplate")
    Q.chatTab=b; b:SetSize(86,23); b:SetFrameStrata("MEDIUM"); b:SetClampedToScreen(true)
    b:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",Q.db.chat.tabX or 20,Q.db.chat.tabY or 28)
    b:SetMovable(true); b:RegisterForDrag("LeftButton"); b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnDragStart",b.StartMoving)
    b:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing(); local left,bottom=self:GetLeft(),self:GetBottom()
        local scale=self:GetEffectiveScale()/UIParent:GetEffectiveScale()
        Q.db.chat.tabX,Q.db.chat.tabY=left*scale,bottom*scale
    end)
    b:SetScript("OnClick",function(_,button)
        if button=="RightButton" then Q.ChatSetMode("smart") else Q.ChatToggle() end
    end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP"); GameTooltip:SetText("HUD Hush chat")
        GameTooltip:AddLine("Click: show/hide until toggled again",1,1,1)
        GameTooltip:AddLine("Right-click: Smart mode. Drag to move.",1,1,1); GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
function Q.UpdateChat(now)
    local c=Q.db.chat
    if not c then return end
    if now>=S.nextScan then S.nextScan=now+2; Q.ScanChat() end
    local active=Q.db.enabled and c.enabled and not c.nativeVisibility
    local preview=Q.picking or Q.preview or Q.peeking or (Q.optionsWindow and Q.optionsWindow:IsShown())
    local manager=_G.EditModeManagerFrame
    if manager and manager.IsEditModeActive and manager:IsEditModeActive() then preview=true end
    if FlareUI and FlareUI.EditPreviewing and FlareUI.EditPreviewing() then preview=true end
    local typing,hover=false,false
    for _,cf in ipairs(S.windows) do
        local box=cf.editBox or _G[(cf.GetName and cf:GetName() or "").."EditBox"]
        if box and box.HasFocus and box:HasFocus() then typing=true end
        if mouse(cf) or mouse(cf.FlareUI_Skin) or mouse(cf.FlareUI_TabBar) or mouse(_G[(cf.GetName and cf:GetName() or "").."Tab"]) then hover=true end
    end
    if c.hover and not hover then for _,r in ipairs(S.records) do if mouse(r.frame) then hover=true; break end end end
    local held=(c.typing and typing) or (c.hover and hover and c.mode=="smart" and S.manual==nil)
    if held then S.untilTime=math.max(S.untilTime,now+c.hoverDelay) end
    if active and c.mode=="smart" and c.showInCombat and InCombatLockdown() and S.manual==nil then
        S.untilTime=math.max(S.untilTime,now+c.duration)
    end
    local visible=not active or preview or (c.typing and typing) or (S.previewUntil and now<S.previewUntil)
    if not visible then
        if S.manual~=nil then visible=S.manual
        elseif c.mode=="always" then visible=true
        elseif c.mode=="smart" then visible=now<S.untilTime or (c.showInCombat and InCombatLockdown()) end
    end
    local target=visible and c.shownOpacity or math.min(c.hiddenOpacity,c.shownOpacity)
    if not active then target=1 end
    if target~=S.target then S.from=S.factor; S.started=now; S.target=target end
    local duration=target>S.factor and c.fadeIn or c.fadeOut
    if not active or preview or c.curve=="instant" or duration==0 then S.factor=target
    elseif S.factor~=target then
        local t=math.min(1,(now-(S.started or now))/duration)
        if c.curve=="smooth" then t=t*t*(3-2*t) end
        S.factor=(S.from or S.factor)+(target-(S.from or S.factor))*t
    end
    for _,r in ipairs(S.records) do r.chatControlled=active; r.chatFactor=active and S.factor or 1 end
    if visible then S.unread=0 end
    if active and c.showTab then
        if not Q.chatTab then createTab() end
        Q.chatTab:SetText(S.manual==true and "Chat: pinned" or S.unread>0 and "Chat ("..S.unread..")" or "Chat")
        Q.chatTab:Show()
    elseif Q.chatTab then Q.chatTab:Hide() end
end
local events=CreateFrame("Frame"); Q.chatEvents=events
for event in pairs(groups) do pcall(events.RegisterEvent,events,event) end
events:SetScript("OnEvent",function(_,event,...) Q.ChatMessage(event,...) end)
