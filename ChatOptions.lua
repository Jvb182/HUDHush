local _,Q=...
function Q.ChatChanged()
    Q.chatState.nextScan=0; Q.Update()
end
local function label(parent,value,x,y,width,font)
    local f=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
    f:SetPoint("TOPLEFT",x,y); f:SetWidth(width or 480); f:SetJustifyH("LEFT"); f:SetText(value); f:SetTextColor(.9,.94,.97); return f
end
function Q.ToggleChatOptions()
    if Q.optionsWindow and Q.optionsWindow:IsShown() and Q.db.optionsTab=="chat" then Q.CloseOptions()
    else Q.ShowOptionsTab("chat") end
end
function Q.BuildChatOptions(parent)
    local p=CreateFrame("Frame","HUDHushChatOptions",parent)
    Q.chatPanel=p
    p:SetSize(600,570); p:SetPoint("TOPLEFT",parent,"TOPLEFT",20,-112); p:EnableMouse(true)
    label(p,"Chat",0,0,510,"GameFontNormalLarge")
    label(p,"Choose when chat appears. These rules also apply during combat.",0,-29,570)
    local refreshers={}
    local function refresh() for _,fn in ipairs(refreshers) do fn() end; Q.ChatChanged() end
    Q.RefreshChatOptions=refresh
    local function button(parent,title,x,y,width,fn)
        local b=Q.StyleButton(CreateFrame("Button",nil,parent,"BackdropTemplate"))
        b:SetPoint("TOPLEFT",x,y); b:SetSize(width,25); b:SetText(title); b:SetScript("OnClick",fn); return b
    end
    local function check(parent,title,x,y,key,trigger,width)
        local b=CreateFrame("CheckButton",nil,parent,"UICheckButtonTemplate")
        b:SetPoint("TOPLEFT",x,y); b:SetSize(25,25); label(b,title,29,-6,width or 210)
        local function values() return trigger and Q.db.chat.triggers or Q.db.chat end
        local read=function() b:SetChecked(values()[key]) end
        refreshers[#refreshers+1]=read; read()
        b:SetScript("OnClick",function(self) values()[key]=self:GetChecked() and true or false; refresh() end)
    end
    check(p,"Enable HUD Hush chat controls",0,-57,"enabled",false,470)
    local status=label(p,"",4,-99,400)
    local modeNames={always="Always visible",smart="Follow rules",hidden="Always hidden"}
    refreshers[#refreshers+1]=function()
        local c=Q.db.chat
        local state=not Q.db.enabled and "OFF: HUD Hush is disabled" or not c.enabled and "OFF: normal chat visibility" or c.nativeVisibility and "FlareUI controls chat visibility" or
            Q.chatState.manual==true and "MANUAL: pinned visible; rules paused" or Q.chatState.manual==false and "MANUAL: pinned hidden; rules paused" or
            "ACTIVE: "..(modeNames[c.mode] or c.mode)
        status:SetText(state)
    end
    local function unpinButton(parent,x,y,width)
        local b=button(parent,"Unpin chat",x,y,width,Q.ChatUnpin)
        refreshers[#refreshers+1]=function()
            b:SetEnabled(Q.db.enabled and Q.db.chat.enabled and not Q.db.chat.nativeVisibility and Q.chatState.manual~=nil)
        end
    end
    unpinButton(p,430,-92,150)
    Q.chatPages={}; Q.chatPageButtons={}
    local function page(key,height)
        local scroll=CreateFrame("ScrollFrame","HUDHushChat"..key.."Scroll",p,"UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT",0,-178); scroll:SetPoint("BOTTOMRIGHT",-26,52)
        local content=CreateFrame("Frame",nil,scroll); content:SetSize(550,height); scroll:SetScrollChild(content)
        Q.chatPages[key]=scroll
        return content
    end
    local rules=page("rules",680)
    local timing=page("timing",540)
    local windows=page("windows",430)
    function Q.ShowChatPage(key)
        if not Q.chatPages[key] then key="rules" end
        Q.db.chat.optionsPage=key
        for name,frame in pairs(Q.chatPages) do frame:SetShown(name==key) end
        for name,b in pairs(Q.chatPageButtons) do
            local title=name=="rules" and "Rules" or name=="timing" and "Timing" or "Windows"
            b:SetText(title); b:SetSelected(name==key)
        end
    end
    for i,item in ipairs({{"rules","Rules"},{"timing","Timing"},{"windows","Windows"}}) do
        local key=item[1]
        Q.chatPageButtons[key]=button(p,item[2],(i-1)*202,-140,196,function() Q.ShowChatPage(key) end)
    end

    label(rules,"VISIBILITY MODE",4,0,490,"GameFontNormal")
    for i,item in ipairs({{"Follow rules","smart"},{"Always visible","always"},{"Always hidden","hidden"}}) do
        local value=item[2]
        button(rules,item[1],4+(i-1)*165,-28,157,function() Q.ChatSetMode(value) end)
    end
    label(rules,"Follow rules keeps chat hidden until a selected message, mouseover or typing reveals it.\nAlways hidden ignores message rules; typing can still reveal if enabled.",4,-69,490)
    check(rules,"Always reveal during combat",0,-118,"showInCombat",false,460)
    label(rules,"Off: the same rules apply in and out of combat.\nOn: show throughout combat, then stay for the Reveal hold set under Timing.",29,-150,460)
    check(rules,"Reveal on mouseover",0,-202,"hover")
    check(rules,"Reveal while typing",250,-202,"typing")
    label(rules,"MESSAGES THAT REVEAL CHAT",4,-252,490,"GameFontNormal")
    for i,item in ipairs(Q.chatTriggers) do
        check(rules,item[2],((i-1)%2)*250,-280-math.floor((i-1)/2)*34,item[1],true)
    end
    label(rules,"Channel numbers: blank = all (only affects the Channels rule).",4,-541,490)
    local edit=CreateFrame("EditBox",nil,rules,"InputBoxTemplate")
    edit:SetPoint("TOPLEFT",10,-569); edit:SetSize(470,25); edit:SetAutoFocus(false); edit:SetMaxLetters(120)
    edit:SetText(Q.db.chat.channelIDs)
    local function save(self) Q.db.chat.channelIDs=self:GetText(); self:ClearFocus(); Q.ChatChanged() end
    edit:SetScript("OnEnterPressed",save)
    edit:SetScript("OnEditFocusLost",function(self) Q.db.chat.channelIDs=self:GetText() end)
    edit:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    label(rules,"Rules run only with HUD Hush chat enabled, FlareUI ownership off and Follow rules selected.\nA manual hide pauses message rules. Use Unpin chat above to resume the selected mode.",4,-619,490)

    label(timing,"CHAT TIMING",4,0,490,"GameFontNormal")
    label(timing,"Each matching message restarts Reveal hold. With combat reveal enabled,\nthe same hold starts when combat ends. General > After combat affects elements.",4,-30,490)
    local curve=label(timing,"",4,-309,490,"GameFontNormal")
    local function refreshCurve() curve:SetText("TRANSITION: "..Q.db.chat.curve) end
    refreshers[#refreshers+1]=refreshCurve
    local sliders={
        {"Reveal hold","duration",1,120,1,"s"},{"After mouse leaves","hoverDelay",0,5,.05,"s"},
        {"Fade in","fadeIn",0,2,.01,"s"},{"Fade out","fadeOut",0,2,.01,"s"},
        {"Visible opacity","shownOpacity",.1,1,.01,"%"},{"Hidden opacity","hiddenOpacity",0,1,.01,"%"},
    }
    for i,item in ipairs(sliders) do
        local key=item[2]; local x=4+((i-1)%2)*250; local y=-110-math.floor((i-1)/2)*75
        local caption=label(timing,"",x,y+24,235)
        local s=CreateFrame("Slider",nil,timing)
        s:SetPoint("TOPLEFT",x,y); s:SetSize(225,14); s:SetOrientation("HORIZONTAL")
        s:SetMinMaxValues(item[3],item[4]); s:SetValueStep(item[5]); s:SetObeyStepOnDrag(true)
        local track=s:CreateTexture(nil,"BACKGROUND"); track:SetAllPoints(); track:SetColorTexture(.13,.21,.3,1)
        s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
        local function captionText(v)
            caption:SetText(item[1] .. (item[6]=="%" and string.format("  %.0f%%",v*100) or string.format(item[5]==1 and "  %.0fs" or "  %.2fs",v)))
        end
        s:SetScript("OnValueChanged",function(_,value)
            if not s.refreshing then
                Q.db.chat[key]=value
                Q.db.chat.hiddenOpacity=math.min(Q.db.chat.hiddenOpacity,Q.db.chat.shownOpacity)
                if (key=="fadeIn" or key=="fadeOut") and value>0 and Q.db.chat.curve=="instant" then Q.db.chat.curve="smooth" end
                refreshCurve()
                Q.ChatChanged()
            end
            captionText(Q.db.chat[key])
        end)
        local read=function() s.refreshing=true; s:SetValue(Q.db.chat[key]); s.refreshing=false; captionText(Q.db.chat[key]) end
        refreshers[#refreshers+1]=read; read()
    end
    for i,name in ipairs({"instant","linear","smooth"}) do
        local value=name
        button(timing,name,4+(i-1)*165,-340,157,function() Q.db.chat.curve=value; refresh() end)
    end
    label(timing,"Fade speeds control the animation, not how long chat stays visible.\nHidden opacity 0% hides the window completely; a higher value leaves a faint chat.",4,-393,490)
    button(timing,"Test reveal",4,-462,157,function()
        Q.CloseOptions(); Q.ChatPreview()
    end)
    button(timing,"Pin hidden",169,-462,157,function() Q.CloseOptions(); Q.ChatManual(false) end)
    unpinButton(timing,334,-462,157)

    label(windows,"WINDOWS TO CONTROL",4,0,490,"GameFontNormal")
    local scope=label(windows,"",4,-30,490)
    refreshers[#refreshers+1]=function() scope:SetText("Currently: "..Q.db.chat.scope) end
    for i,item in ipairs({{"Main window","main"},{"Docked windows","docked"},{"All windows","all"}}) do
        local value=item[2]
        button(windows,item[1],4+(i-1)*165,-59,157,function() Q.db.chat.scope=value; refresh() end)
    end
    check(windows,"Include combat log",0,-107,"combatLog",false,460)
    check(windows,"Keep quick Chat button visible",0,-143,"showTab",false,460)
    label(windows,"FLAREUI COMPATIBILITY",4,-208,490,"GameFontNormal")
    check(windows,"Let FlareUI control chat visibility",0,-239,"nativeVisibility",false,460)
    label(windows,"On: HUD Hush releases chat visibility; its rules, timers and quick Chat button stop.\nOff: HUD Hush controls chat. Set FlareUI's own chat visibility to Always to avoid two faders.\nChoosing a HUD Hush mode or using the quick toggle takes control back.",4,-280,490)
    label(windows,"No messages are removed. Your normal chat history remains available.",4,-370,490)
    local footer=label(p,"A quick toggle pins chat visible or hidden. Unpin chat returns to the selected mode.\nBind the toggle or hold-to-peek under Key Bindings > HUD Hush.",20,0,500)
    footer:ClearAllPoints(); footer:SetPoint("BOTTOMLEFT",p,"BOTTOMLEFT",0,0); footer:SetHeight(32)
    p:SetScript("OnShow",function() Q.ShowChatPage(Q.db.chat.optionsPage or "rules"); refresh() end)
    p:SetScript("OnHide",function() Q.Update() end)
    Q.ShowChatPage(Q.db.chat.optionsPage or "rules")
    p:Hide()
end
