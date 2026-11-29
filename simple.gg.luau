-- simple.gg | Milenium UI | Ragebot, fire rate and local cosmetic overrides
-- Milenium UI credit: @finobe. Gameplay modules adapted from the supplied JewHub baseline.

-- Ragebot gun packet and positioning adapted from the user-supplied source credited to Srilangish.

local function createMileniumUI(library)
    local Input=game:GetService("UserInputService")
    local Run=game:GetService("RunService")
    local ui={destroyed=false,supportsKeybinds=true}
    local nativeWindow
    local pages,sections,groups,keybinds={},{},{},{}
    local callbacks={}
    local serial=0
    local palettes={Rose={226,120,152},Ocean={70,165,255},Violet={155,150,219},Emerald={55,210,150},Amber={255,185,65},Midnight={19,0,255}}
    local appearance={theme="Violet",accent={155,150,219},startHidden=false}
    local layout={
        {"Ragebot",{"Main","Targeting","Positioning","Firing"}},
        {"Fire rate",{"Main"}},
        {"Skins",{"Changer"}},
        {"Settings",{"Configs","Appearance","Keybinds","Session"}},
    }
    local routes={
        Ragebot={"Ragebot","Main","Left","Ragebot"},
        ["Rage Targeting"]={"Ragebot","Targeting","Left","Target selection"},
        ["Rage Players"]={"Ragebot","Targeting","Right","Player lists"},
        ["Rage Timing"]={"Ragebot","Firing","Left","Firing cadence"},
        ["Rage Status"]={"Ragebot","Firing","Right","Status"},
        ["Rage Positioning"]={"Ragebot","Positioning","Left","Near-target position"},
        ["Rage Bounds"]={"Ragebot","Positioning","Right","Position limits"},
        ["Fire Rate"]={"Fire rate","Main","Left","Rapid fire"},
        ["Fire Rate Status"]={"Fire rate","Main","Right","Fire-rate status"},
        ["Skin Changer"]={"Skins","Changer","Left","Cosmetic selection"},
        ["Skin Info"]={"Skins","Changer","Right","Cosmetic notes"},
        Configs={"Settings","Configs","Left","Save and load"},
        Appearance={"Settings","Appearance","Left","Accent"},
        Startup={"Settings","Appearance","Right","Startup"},
        Keybinds={"Settings","Keybinds","Left","Feature keys"},
        Session={"Settings","Session","Left","Session"},
    }
    local weaponRoute={"Ragebot","Main","Right","Weapon selection"}
    local flagRoutes={RB_preferred=weaponRoute,RB_meleeAttack=weaponRoute,RB_gunPacket=weaponRoute,RB_autoSwitch=weaponRoute,RB_autoReload=weaponRoute,RB_interval=weaponRoute}
    local function identifier(options)
        serial+=1
        return options.Flag or "SH_UI_"..serial
    end
    local function section(route)
        local key=table.concat(route,"/")
        if sections[key] then return sections[key]end
        local side=pages[route[1]][route[2]][route[3]]
        local object=side.column:section({name=route[4],size=1})
        table.insert(side.sections,object)
        for _,item in ipairs(side.sections)do item.items.outline.Size=UDim2.new(1,0,1/#side.sections,-10)end
        sections[key]=object
        return object
    end
    function ui:IsVisible()return not self.destroyed and nativeWindow~=nil and library.items.Enabled end
    function ui:Notify(info)
        if not self.destroyed then library.notifications:create_notification({name=info.Title or "simple.gg",info=tostring(info.Content or ""),lifetime=info.Duration or 5})end
    end
    function ui:OnUnload(callback)table.insert(callbacks,callback)end
    function ui:Destroy()
        if self.destroyed then return end
        self.destroyed=true
        for _,callback in ipairs(callbacks)do
            local ok,reason=pcall(callback)
            if not ok then warn("[simple.gg cleanup] "..tostring(reason))end
        end
        library:unload_menu()
    end
    local function toggleMenu(visible)
        if ui.destroyed then return end
        library:close_element()
        nativeWindow.toggle_menu(visible)
    end
    function ui:ApplyStartupVisibility()if appearance.startHidden then toggleMenu(false)end end
    function ui:ExportAppearance()return {theme=appearance.theme,accent=table.clone(appearance.accent),startHidden=appearance.startHidden}end
    function ui:PrepareAppearance(saved)
        if saved==nil then return function()end end
        assert(type(saved)=="table" and palettes[saved.theme],"Invalid accent preset")
        assert(type(saved.accent)=="table" and #saved.accent==3,"Invalid accent colour")
        local accent={}
        for index=1,3 do
            local channel=saved.accent[index]
            assert(type(channel)=="number" and channel==channel and channel>=0 and channel<=255 and channel%1==0,"Invalid accent channel")
            accent[index]=channel
        end
        assert(saved.startHidden==nil or type(saved.startHidden)=="boolean","Invalid startup visibility")
        local theme,hidden=saved.theme,saved.startHidden==true
        return function()
            ui.themeControl:Set({theme})
            ui.accentControl:Set(Color3.fromRGB(table.unpack(accent)))
            ui.hiddenControl:Set(hidden)
        end
    end
    local modifiers={LAlt="LeftAlt",RAlt="RightAlt",LCtrl="LeftControl",RCtrl="RightControl",LShift="LeftShift",RShift="RightShift",Tab="Tab",CapsLock="CapsLock"}
    local mouseKeys={MB1=Enum.UserInputType.MouseButton1,MB2=Enum.UserInputType.MouseButton2,MB3=Enum.UserInputType.MouseButton3}
    local function nativeKey(key)
        if key=="None" then return "NONE"end
        return mouseKeys[key] or Enum.KeyCode[key]
    end
    local function exportKey(key)
        if key=="NONE" or key==nil then return "None"end
        for name,value in pairs(mouseKeys)do if key==value then return name end end
        return key.Name
    end
    local function allowed(record)
        if ui.destroyed or Input:GetFocusedTextBox() or record.native.binding then return false end
        if mouseKeys[exportKey(record.native.key)] and ui:IsVisible()then return false end
        for _,key in ipairs(record.modifiers)do if not Input:IsKeyDown(Enum.KeyCode[modifiers[key]])then return false end end
        return true
    end
    local function syncBind(record)
        record.muted=true
        record.native.set(record.control.Value)
        record.muted=false
    end
    function ui:ExportKeybinds()
        local result={}
        for id,record in pairs(keybinds)do
            result[id]={key=exportKey(record.native.key),mode=record.native.mode,modifiers=table.clone(record.modifiers)}
        end
        return result
    end
    function ui:PrepareKeybinds(saved)
        if saved==nil then return function()end end
        assert(type(saved)=="table","Invalid keybind settings")
        local prepared={}
        for id,entry in pairs(saved)do
            assert(type(id)=="string" and type(entry)=="table","Invalid keybind entry")
            assert(entry.mode=="Toggle" or entry.mode=="Hold","Invalid keybind mode")
            assert(type(entry.key)=="string","Invalid keybind key")
            local ok,key=pcall(nativeKey,entry.key)
            assert(ok and key~=nil and entry.key~="Unknown","Unknown keybind key")
            local copied,seen={},{}
            assert(entry.modifiers==nil or type(entry.modifiers)=="table","Invalid modifiers")
            for _,modifier in ipairs(entry.modifiers or {})do
                assert(modifiers[modifier] and not seen[modifier] and #copied<8,"Invalid modifier")
                seen[modifier]=true table.insert(copied,modifier)
            end
            if keybinds[id]then prepared[id]={key=key,mode=entry.mode,modifiers=copied}end
        end
        return function()
            for id,entry in pairs(prepared)do
                local record=keybinds[id]
                record.muted=true
                record.modifiers=entry.modifiers
                record.native.set({key=entry.key,mode=entry.mode,active=record.control.Value})
                record.muted=false
                syncBind(record)
            end
        end
    end
    local function bindToggle(id,model,name)
        local record={control=model,muted=true,modifiers={}}
        record.native=section(routes.Keybinds):keybind({name=name,flag=id.."_Keybind",key=id=="RB_enabled" and Enum.KeyCode.RightAlt or "NONE",
            default=model.Value,mode="Toggle",modes={"Toggle","Hold"},callback=function(value)
                if record.muted or not record.native or ui.destroyed then return end
                if allowed(record) and model.Value~=value then model:Set(value) else syncBind(record)end
            end})
        record.muted=false
        keybinds[id]=record
        syncBind(record)
    end
    local function wrapName(object,space)
        local label=object.items.name
        if label then
            label.TextSize=14 label.TextWrapped=true label.AutomaticSize=Enum.AutomaticSize.Y
            label.Size=UDim2.new(1,-(space or 8),0,0)
        end
    end
    local function makeGroup(name)
        if groups[name]then return groups[name]end
        local route=assert(routes[name],"Unknown simple.gg UI group: "..tostring(name))
        local native=section(route)
        local group={}
        function group:CreateLabel(text)
            local current=tostring(text)
            local object=native:label({name=current})
            wrapName(object)
            return {Set=function(_,value)
                value=tostring(value)
                if not ui.destroyed and value~=current then object.items.name.Text=value current=value end
            end}
        end
        function group:CreateButton(options)
            return native:button({name=options.Name,callback=function()if not ui.destroyed then options.Callback()end end})
        end
        function group:CreateColorPicker(options)
            local ready,muted=false,false
            local object=native:colorpicker({name=options.Name,flag=identifier(options),color=options.Color,callback=function(value)
                if ready and not muted and not ui.destroyed and options.Callback then options.Callback(value)end
            end})
            ready=true
            return {native=object,Set=function(_,value)
                if ui.destroyed then return end
                muted=true object.set(value) muted=false
                if options.Callback then options.Callback(value)end
            end}
        end
        local function control(kind,options)
            local native=flagRoutes[options.Flag] and section(flagRoutes[options.Flag]) or native
            local id=identifier(options)
            local object
            local ready,muted=false,false
            local model={}
            local function normalize(value)
                if kind=="Toggle"then return value==true end
                if kind=="Slider"then
                    local low,high=options.Range[1],options.Range[2]
                    local step=options.Increment or 1
                    return math.clamp(low+math.floor((tonumber(value)-low)/step+0.5)*step,low,high)
                end
                if kind=="Dropdown"then
                    if options.MultipleOptions then return table.clone(value or {})end
                    return {type(value)=="table" and value[1] or value}
                end
                return tostring(value)
            end
            local function nativeValue(value)
                if kind=="Dropdown" and not options.MultipleOptions then return value[1]end
                return value
            end
            local function changed(value)
                if not ready or muted or ui.destroyed then return end
                local normalized=normalize(value)
                model.Value=normalized
                if kind=="Slider" and value~=normalized then muted=true object.set(normalized) muted=false end
                if keybinds[id]then syncBind(keybinds[id])end
                if options.Callback then options.Callback(normalized)end
            end
            local cfg={name=options.Name,flag=id,callback=changed}
            if kind=="Toggle"then
                cfg.default=options.CurrentValue==true cfg.type="toggle"
                object=native:toggle(cfg) model.Value=cfg.default
            elseif kind=="Slider"then
                cfg.min,cfg.max=options.Range[1],options.Range[2]
                cfg.default=options.CurrentValue or cfg.min cfg.interval=options.Increment or 1 cfg.suffix=options.Suffix or ""
                object=native:slider(cfg) model.Value=cfg.default
            elseif kind=="Dropdown"then
                cfg.items=table.clone(options.Options) cfg.multi=options.MultipleOptions==true
                cfg.default=options.MultipleOptions and table.clone(options.CurrentOption or {}) or (options.CurrentOption or {})[1]
                object=native:dropdown(cfg) model.Value=options.CurrentOption
            else
                cfg.default=tostring(options.CurrentValue or "") cfg.placeholder=options.PlaceholderText or ""
                object=native:textbox(cfg) model.Value=cfg.default
                object.items.input.ClearTextOnFocus=options.RemoveTextAfterFocusLost==true
            end
            model.native=object
            wrapName(object,kind=="Toggle" and 50 or (kind=="Slider" and 70 or 8))
            function model:Set(value)
                if ui.destroyed then return end
                local normalized=normalize(value)
                model.Value=normalized
                muted=true object.set(nativeValue(normalized)) muted=false
                if keybinds[id]then syncBind(keybinds[id])end
                if options.Callback then options.Callback(normalized)end
            end
            if kind=="Dropdown"then
                function model:Refresh(values)
                    if ui.destroyed then return end
                    options.Options=table.clone(values)
                    muted=true object.refresh_options(values) muted=false
                end
            end
            ready=true
            if kind=="Toggle"then bindToggle(id,model,options.Name)end
            return model
        end
        for _,kind in ipairs({"Toggle","Slider","Dropdown","Input"})do
            group["Create"..kind]=function(_,options)return control(kind,options)end
        end
        groups[name]=group
        return group
    end
    function ui:CreateWindow()
        assert(not nativeWindow,"simple.gg window already exists")
        nativeWindow=library:window({name="simple.gg",suffix=" 🔮",game_info="Roblox RIVALS",size=UDim2.fromOffset(1000,700)})
        for _,entry in ipairs(layout)do
            local nativePages=table.pack(nativeWindow:tab({name=entry[1],tabs=entry[2]}))
            pages[entry[1]]={}
            for index,name in ipairs(entry[2])do
                local page=assert(nativePages[index],"Milenium subpage was not returned")
                pages[entry[1]][name]={Left={column=page:column({size=1}),sections={}},Right={column=page:column({size=1}),sections={}}}
            end
        end
        local style=makeGroup("Appearance")
        ui.themeControl=style:CreateDropdown({Name="Accent preset",Flag="UI_Theme",Options={"Violet","Ocean","Rose","Emerald","Amber","Midnight"},CurrentOption={"Violet"},Callback=function(value)
            appearance.theme=value[1]
            ui.accentControl:Set(Color3.fromRGB(table.unpack(palettes[value[1]])))
        end})
        ui.accentControl=style:CreateColorPicker({Name="Accent colour",Flag="UI_Accent",Color=Color3.fromRGB(table.unpack(appearance.accent)),Callback=function(value)
            appearance.accent={math.floor(value.R*255+0.5),math.floor(value.G*255+0.5),math.floor(value.B*255+0.5)}
            library:update_theme("accent",value)
        end})
        ui.hiddenControl=makeGroup("Startup"):CreateToggle({Name="Start with menu hidden",Flag="UI_StartHidden",CurrentValue=false,Callback=function(value)appearance.startHidden=value end})
        makeGroup("Keybinds"):CreateLabel("Click a key field to bind it; Escape clears it. Right-click for Toggle or Hold. Right Shift shows/hides the menu.")
        library:connection(Input.InputBegan,function(input,processed)
            if not processed and not Input:GetFocusedTextBox() and input.KeyCode==Enum.KeyCode.RightShift then toggleMenu(not ui:IsVisible())end
        end)
        library:connection(Run.Heartbeat,function()
            if ui.destroyed then return end
            for _,record in pairs(keybinds)do
                if record.native.mode=="Hold"then
                    local key=record.native.key
                    local held=false
                    if key~="NONE" and allowed(record)then
                        local name=exportKey(key)
                        held=mouseKeys[name] and Input:IsMouseButtonPressed(key) or (not mouseKeys[name] and Input:IsKeyDown(key))
                    end
                    if record.control.Value~=held then record.control:Set(held)end
                end
            end
        end)
        local window={}
        function window:CreateTab(name)return makeGroup(name)end
        return window
    end
    return ui
end



-- Gun camera packet and near-target movement adapted from the readable ragebot
-- supplied by the user, credited in that file to Srilangish.
-- Target lists, scheduling, config validation and cleanup are simple.gg integration.
local function parseRagePlayers(text)
    assert(type(text)=="string" and #text<=2000,"Player lists must contain at most 2000 characters")
    local result={ids={},names={}}
    local count=0
    for token in text:gmatch("[^,%s;]+") do
        token=token:gsub("^@","")
        assert(token:match("^[%w_]+$"),"Use usernames or numeric user IDs, separated by commas")
        local id=token:match("^%d+$") and tonumber(token)
        if id then
            assert(id>0 and id%1==0 and id<=9007199254740991,"Invalid player user ID")
            result.ids[id]=true
        else result.names[token:lower()]=true end
        count+=1
        assert(count<=100,"Player lists support at most 100 entries")
    end
    return result
end

local function ragePlayerMatches(list,other)
    return list.ids[other.UserId]==true or list.names[other.Name:lower()]==true
end

local function ragePlayerRank(state,lists,other)
    if ragePlayerMatches(lists.ignored,other) then return nil end
    local priority=ragePlayerMatches(lists.priority,other)
    if state.onlyPriority and not priority then return nil end
    return state.prioritizeList and priority and 1 or 0
end

local function chooseRankedRageTarget(candidates,current,sticky)
    local best,previous
    for _,candidate in ipairs(candidates) do
        if candidate.player==current then previous=candidate end
        if not best or candidate.rank>best.rank
            or (candidate.rank==best.rank and (candidate.score<best.score
                or (candidate.score==best.score and (candidate.distance<best.distance
                    or (candidate.distance==best.distance and candidate.player.UserId<best.player.UserId))))) then
            best=candidate
        end
    end
    -- Sticky selection never blocks a newly eligible player in a higher priority tier.
    if sticky and previous and best and previous.rank>=best.rank then return previous end
    return best
end

local function rageAttackDelay(state,item,multiplier)
    multiplier=math.max(1,tonumber(multiplier) or 1)
    local requested=math.max(0.0005,state.intervalMs/1000)/multiplier
    local info=item and item.Info
    local cooldown=info and info.ShootCooldown
    if state.respectCooldown and type(cooldown)=="number" and cooldown==cooldown and cooldown>=0 and cooldown<=60 then
        -- Info.ShootCooldown is already adjusted by the existing rapid-fire feature.
        requested=math.max(requested,cooldown)
    end
    return math.max(0.0005,requested)
end

local function ragePositionAllowed(state,point,target)
    if state.limitHeight and (point.Y<state.minBoundsY or point.Y>state.maxBoundsY) then return false end
    return (point-target).Magnitude<=state.maxPositionDistance
end

local function validateRageSourceSettings(saved,result)
    result.gunPacket=saved.gunPacket==nil and "Legacy" or saved.gunPacket
    assert(result.gunPacket=="Source" or result.gunPacket=="Legacy","Invalid gun packet format")
    result.positionMode=saved.positionMode==nil and "Clear offsets" or saved.positionMode
    assert(result.positionMode=="Random radius" or result.positionMode=="Behind target" or result.positionMode=="Clear offsets","Invalid near-target positioning mode")
    result.limitHeight=saved.limitHeight==nil or saved.limitHeight==true
    assert(saved.limitHeight==nil or type(saved.limitHeight)=="boolean","Invalid position-height toggle")
    for key,spec in pairs({minRadius={3,0.5,25},maxRadius={8,0.5,25},minHeight={-1,-10,10},maxHeight={3,-10,10},
        behindDistance={5,0.5,25},minBoundsY={0,-1000,1000},maxBoundsY={200,-1000,2000},maxPositionDistance={25,1,50}}) do
        local value=saved[key]==nil and spec[1] or saved[key]
        assert(type(value)=="number" and value==value and value>=spec[2] and value<=spec[3],"Invalid ragebot position setting: "..key)
        result[key]=value
    end
    assert(result.minRadius<=result.maxRadius,"Minimum radius exceeds maximum radius")
    assert(result.minHeight<=result.maxHeight,"Minimum offset height exceeds maximum offset height")
    assert(result.minBoundsY<=result.maxBoundsY,"Minimum arena height exceeds maximum arena height")
    return result
end

local function validateRageEnhancements(saved,result)
    for key,default in pairs({respectCooldown=true,limitFOV=false,prioritizeList=true,onlyPriority=false,notifyPriority=false}) do
        local value=saved[key]
        assert(value==nil or type(value)=="boolean","Invalid ragebot setting: "..key)
        if value==nil then result[key]=default else result[key]=value end
    end
    for key,spec in pairs({scanMs={100,25,500},reactionMs={0,0,1000},fovRadius={300,20,1000},
        shotsPerBurst={1,1,5},burstPauseMs={0,0,2000}}) do
        local value=saved[key]==nil and spec[1] or saved[key]
        assert(type(value)=="number" and value==value and value>=spec[2] and value<=spec[3]
            and value%1==0,"Invalid ragebot setting: "..key)
        result[key]=value
    end
    for _,key in ipairs({"priorityList","ignoreList"}) do
        local value=saved[key]==nil and "" or saved[key]
        parseRagePlayers(value)
        result[key]=value
    end
    return result
end

local function validateRageConfig(saved)
    assert(type(saved) == "table", "Ragebot settings are missing.")
    local result = {}
    for _, key in { "enabled", "holdV", "teamCheck", "wallCheck", "autoSwitch", "autoReload", "snapCamera" } do
        assert(type(saved[key]) == "boolean", "Invalid ragebot setting: " .. key)
        result[key] = saved[key]
    end
    -- Profiles saved before point-blank mode keep their original firing behavior.
    for key, default in pairs({ pointBlank = false, skipDeflect = true, sticky = true }) do
        assert(saved[key] == nil or type(saved[key]) == "boolean", "Invalid ragebot setting: " .. key)
        if saved[key] == nil then result[key] = default else result[key] = saved[key] end
    end
    result.settleMs=saved.settleMs==nil and 50 or saved.settleMs
    assert(type(result.settleMs)=="number" and result.settleMs==result.settleMs and result.settleMs>=0 and result.settleMs<=250,"Invalid point-blank settling time.")
    result.holdMs=saved.holdMs==nil and 150 or saved.holdMs
    assert(type(result.holdMs)=="number" and result.holdMs==result.holdMs and result.holdMs>=0 and result.holdMs<=1000,"Invalid post-attack hold time.")
    result.meleeDispatch=saved.meleeDispatch==nil and "Native controller" or saved.meleeDispatch
    assert(result.meleeDispatch=="Native controller" or result.meleeDispatch=="Direct UseItem" or result.meleeDispatch=="Planned UseItem","Invalid melee dispatch mode.")
    result.meleeDispatch="Planned UseItem"
    result.settleMs,result.holdMs=0,0
    result.meleeAttack=saved.meleeAttack==nil and "Light" or saved.meleeAttack
    assert(result.meleeAttack=="Light" or result.meleeAttack=="Heavy","Invalid melee attack mode.")
    for key, bounds in { range = { 10, 2000 }, intervalMs = { 0.5, 1000 } } do
        local value = saved[key]
        assert(type(value) == "number" and value == value and value >= bounds[1]
            and value <= bounds[2], "Invalid ragebot setting: " .. key)
        result[key] = value
    end
    assert(saved.part == "Head" or saved.part == "Body" or saved.part == "Random", "Invalid ragebot hit part.")
    assert(saved.priority == "Distance" or saved.priority == "Health" or saved.priority == "Flagged" or saved.priority == "Crosshair", "Invalid ragebot target priority.")
    assert(saved.preferred == "Primary" or saved.preferred == "Secondary" or saved.preferred == "Melee", "Invalid preferred weapon.")
    result.part, result.priority, result.preferred = saved.part, saved.priority, saved.preferred
    return validateRageSourceSettings(saved,validateRageEnhancements(saved,result))
end

local function installRagebot(window, Rayfield, player)
    local RS = game:GetService("ReplicatedStorage")
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local Input = game:GetService("UserInputService")
    local state = { enabled = false, holdV = false, teamCheck = true, wallCheck = false,
        pointBlank = true, skipDeflect = true, sticky = true, settleMs = 0, holdMs = 0, meleeDispatch = "Planned UseItem", meleeAttack = "Light",
        autoSwitch = true, autoReload = true, snapCamera = false, range = 500,
        intervalMs = 0.5, part = "Head", priority = "Distance", preferred = "Primary",
        respectCooldown=false,limitFOV=false,prioritizeList=true,onlyPriority=false,notifyPriority=false,
        scanMs=100,reactionMs=0,fovRadius=300,shotsPerBurst=1,burstPauseMs=0,priorityList="",ignoreList="",
        gunPacket="Source",positionMode="Random radius",minRadius=3,maxRadius=8,minHeight=-1,maxHeight=3,
        behindDistance=5,limitHeight=true,minBoundsY=0,maxBoundsY=200,maxPositionDistance=25 }
    local tab = window:CreateTab("Ragebot", 4483362458)
    local label = tab:CreateLabel("Loading weapon controller…")
    local widgets, connections, patches = {}, {}, {}
    local targetTab=window:CreateTab("Rage Targeting",4483362458)
    local playerTab=window:CreateTab("Rage Players",4483362458)
    local timingTab=window:CreateTab("Rage Timing",4483362458)
    local statusTab=window:CreateTab("Rage Status",4483362458)
    local positionTab=window:CreateTab("Rage Positioning",4483362458)
    local boundsTab=window:CreateTab("Rage Bounds",4483362458)
    local diagnosticLabel=statusTab:CreateLabel("No requests sent.")
    local lists={priority=parseRagePlayers(state.priorityList),ignored=parseRagePlayers(state.ignoreList)}
    local targetReadyAt,burstCount,burstTotal,lastPriorityNotice=0,0,0,-math.huge
    local burstItem,burstTarget
    local lastDiagnostics
    local alive, ready = true, false
    local applyingConfig=false
    local targetPlayer, targetPart, shootingItem, shootingAction
    local fighterController, mechanics
    local featurePack
    local lastFire, lastEquip, lastReload = -math.huge, -math.huge, -math.huge
    local requestedSlot,equipFighter
    local now = os.clock
    local nextScan=0
    local nextAttackAt=0
    local renderName = "SimpleHubRage_" .. game:GetService("HttpService"):GenerateGUID(false)
    local restoreName = renderName .. "_Restore"
    local steadyName=renderName.."_SteadyCamera"
    local pendingRestore,pendingAttack,pendingRecovery
    local controllerDecision,acceptedMelee= nil,0
    local sentCount, directMeleeCount = 0, 0
    local message, lastLabel, sinceLabel = "Off", nil, 0
    local function clearTarget()
        targetPlayer, targetPart = nil, nil
        targetReadyAt,burstCount,burstItem,burstTarget=0,0,nil,nil
        nextScan=0
    end
    local function finishShooting()
        -- Direct actions do not own native controller input or animation state.
        shootingItem,shootingAction=nil,nil
    end
    local function restorePosition()
        RunService:UnbindFromRenderStep(steadyName)
        pendingAttack=nil
        pendingRecovery=nil
        local saved = pendingRestore
        pendingRestore = nil
        if saved and saved.root.Parent and player.Character == saved.character then
            saved.root.CFrame = saved.cframe
            if saved.linear then saved.root.AssemblyLinearVelocity=saved.linear end
            if saved.angular then saved.root.AssemblyAngularVelocity=saved.angular end
        end
    end
    local function pause(text)
        nextAttackAt=0
        restorePosition()
        clearTarget()
        finishShooting()
        message = text
    end
    local function cleanup()
        if not alive then return end
        alive = false
        pause("Unloaded")
        RunService:UnbindFromRenderStep(renderName)
        RunService:UnbindFromRenderStep(restoreName)
        for _, connection in connections do connection:Disconnect() end
        for index = #patches, 1, -1 do
            local patch = patches[index]
            if patch.module[patch.key] == patch.wrapper then patch.module[patch.key] = patch.ownOriginal end
        end
    end
    local function applySettings(normalized)
        widgets.enabled:Set(false)
        applyingConfig=true
        for key,value in pairs(normalized) do
            if key~="enabled" then
                local isDropdown=key=="part" or key=="priority" or key=="preferred" or key=="meleeAttack"
                    or key=="meleeDispatch" or key=="gunPacket" or key=="positionMode"
                if widgets[key] then widgets[key]:Set(isDropdown and {value} or value) else state[key]=value end
            end
        end
        applyingConfig=false
        widgets.enabled:Set(normalized.enabled)
    end
    local function toggle(name, key)
        widgets[key] = tab:CreateToggle({ Name = name, CurrentValue = state[key], Flag = "RB_" .. key,
            Callback = function(value)
                state[key] = value
                restorePosition()
                clearTarget()
                if key == "pointBlank" and not value then restorePosition() end
                if key == "enabled" and not value then pause("Off") end
                if key == "enabled" and value and not ready then
                    Rayfield:Notify({ Title = "Ragebot", Content = "Read the weapon-controller status in this tab.", Duration = 6 })
                end
            end })
    end
    local function dropdown(name, key, options)
        widgets[key] = tab:CreateDropdown({ Name = name, Options = options, CurrentOption = { state[key] },
            MultipleOptions = false, Flag = "RB_" .. key, Callback = function(value)
                state[key] = type(value) == "table" and value[1] or value
                restorePosition()
                clearTarget()
            end })
    end
    toggle("Enable ragebot", "enabled")
    toggle("Only while holding V", "holdV")
    toggle("Point-blank attacks (near-target position)", "pointBlank")
    toggle("Keep target until invalid", "sticky")
    dropdown("Target part", "part", { "Head", "Body", "Random" })
    dropdown("Gun packet format", "gunPacket", { "Source", "Legacy" })
    dropdown("Target priority", "priority", { "Distance", "Health", "Crosshair" })
    dropdown("Preferred weapon slot", "preferred", { "Primary", "Secondary", "Melee" })
    dropdown("Melee attack", "meleeAttack", { "Light", "Heavy" })
    tab:CreateButton({Name="Apply melee preset",Callback=function()
        widgets.enabled:Set(false)
        widgets.preferred:Set({"Melee"})
        widgets.meleeAttack:Set({"Light"})
        widgets.part:Set({"Head"})
        widgets.pointBlank:Set(true)
        widgets.snapCamera:Set(false)
        widgets.wallCheck:Set(false)
        widgets.holdV:Set(false)
        widgets.sticky:Set(true)
        widgets.intervalMs:Set(50)
        widgets.enabled:Set(true)
        Rayfield:Notify({Title="Ragebot preset",Content="Separate melee/gun plans; early render restoration; no camera hold. Change Preferred weapon slot for guns. Sends are not confirmed hits.",Duration=8})
    end})
    toggle("Switch guns when empty", "autoSwitch")
    toggle("Auto reload", "autoReload")
    toggle("Ignore teammates / allies", "teamCheck")
    toggle("Check line of sight", "wallCheck")
    toggle("Skip deflecting katana / chainsaw", "skipDeflect")
    toggle("Snap camera to target", "snapCamera")
    widgets.range = tab:CreateSlider({ Name = "Maximum target distance", Range = { 10, 2000 },
        Increment = 10, Suffix = "studs", CurrentValue = state.range, Flag = "RB_range",
        Callback = function(value) state.range = value end })
    widgets.intervalMs = tab:CreateSlider({ Name = "Minimum firing interval", Range = { 0.5, 1000 },
        Increment = 0.5, Suffix = "ms", CurrentValue = state.intervalMs, Flag = "RB_interval",
        Callback = function(value) state.intervalMs = value end })
    tab:CreateLabel("Choose a weapon and target settings. Assign a key beside Enable ragebot; V is the optional extra hold condition.")
    tab:CreateLabel("Speed multiplier: Fire rate → Main → Rapid fire.")
    local function optionToggle(where,name,key)
        widgets[key]=where:CreateToggle({Name=name,Flag="RB_"..key,CurrentValue=state[key],Callback=function(value)
            state[key]=value restorePosition() clearTarget() nextAttackAt=0
        end})
    end
    local function optionNumber(where,name,key,low,high,step,suffix)
        widgets[key]=where:CreateSlider({Name=name,Flag="RB_"..key,Range={low,high},Increment=step,
            Suffix=suffix or "",CurrentValue=state[key],Callback=function(value)
                state[key]=value
                local partner=({minRadius="maxRadius",maxRadius="minRadius",minHeight="maxHeight",maxHeight="minHeight",minBoundsY="maxBoundsY",maxBoundsY="minBoundsY"})[key]
                if not applyingConfig and partner and ((key:sub(1,3)=="min" and value>state[partner]) or (key:sub(1,3)=="max" and value<state[partner])) then
                    if widgets[partner] then widgets[partner]:Set(value) else state[partner]=value end
                end
                restorePosition() clearTarget() nextAttackAt=0
            end})
    end
    widgets.positionMode=positionTab:CreateDropdown({Name="Near-target positioning",Options={"Random radius","Behind target","Clear offsets"},
        CurrentOption={state.positionMode},Flag="RB_positionMode",MultipleOptions=false,Callback=function(value)
            state.positionMode=type(value)=="table" and value[1] or value
            restorePosition() clearTarget() nextAttackAt=0
        end})
    optionNumber(positionTab,"Minimum radius","minRadius",0.5,25,0.5,"studs")
    optionNumber(positionTab,"Maximum radius","maxRadius",0.5,25,0.5,"studs")
    optionNumber(positionTab,"Minimum height offset","minHeight",-10,10,0.5,"studs")
    optionNumber(positionTab,"Maximum height offset","maxHeight",-10,10,0.5,"studs")
    optionNumber(positionTab,"Behind-target distance","behindDistance",0.5,25,0.5,"studs")
    positionTab:CreateLabel("Source positioning changes your root only for the attack. Position and velocities restore before the next rendered frame.")
    optionToggle(boundsTab,"Limit attack position height","limitHeight")
    optionNumber(boundsTab,"Minimum arena height","minBoundsY",-1000,1000,1,"studs")
    optionNumber(boundsTab,"Maximum arena height","maxBoundsY",-1000,2000,1,"studs")
    optionNumber(boundsTab,"Maximum offset from target","maxPositionDistance",1,50,1,"studs")
    boundsTab:CreateLabel("Bounds apply to Random radius and Behind target. If no clear in-bounds position exists, no attack is sent.")
    tab:CreateButton({Name="Apply source gun preset",Callback=function()
        local preset=validateRageConfig(state)
        for key,value in pairs({gunPacket="Source",preferred="Primary",part="Head",pointBlank=true,positionMode="Random radius",
            minRadius=3,maxRadius=8,minHeight=-1,maxHeight=3,behindDistance=5,limitHeight=true,minBoundsY=0,maxBoundsY=200,
            maxPositionDistance=25,range=500,intervalMs=0.5,respectCooldown=false,reactionMs=0,shotsPerBurst=1,burstPauseMs=0,
            skipDeflect=true,snapCamera=false}) do preset[key]=value end
        applySettings(validateRageConfig(preset))
        Rayfield:Notify({Title="Source gun preset",Content="Applied the supplied camera packet, positioning and firing interval. Ragebot stays in its current enabled/off state.",Duration=6})
    end})
    optionToggle(targetTab,"Limit targeting to FOV","limitFOV")
    optionNumber(targetTab,"Targeting FOV radius","fovRadius",20,1000,10,"px")
    optionNumber(targetTab,"Target scan interval","scanMs",25,500,25,"ms")
    optionNumber(targetTab,"Reaction time on a new target","reactionMs",0,1000,10,"ms")
    targetTab:CreateLabel("Priority players preempt ordinary sticky targets. Allies, protection, range and line-of-sight filters still apply.")
    local function playerListInput(name,key,cacheKey)
        widgets[key]=playerTab:CreateInput({Name=name,Flag="RB_"..key,CurrentValue=state[key],
            PlaceholderText="username, 123456789",RemoveTextAfterFocusLost=false,Callback=function(value)
                local ok,parsed=pcall(parseRagePlayers,value)
                if not ok then
                    Rayfield:Notify({Title="Player list",Content=tostring(parsed),Duration=5})
                    widgets[key]:Set(state[key]) return
                end
                state[key]=value lists[cacheKey]=parsed
                restorePosition() clearTarget() nextAttackAt=0
            end})
    end
    playerListInput("Priority usernames / user IDs","priorityList","priority")
    playerListInput("Ignored usernames / user IDs","ignoreList","ignored")
    optionToggle(playerTab,"Prefer priority players","prioritizeList")
    optionToggle(playerTab,"Only target the priority list","onlyPriority")
    optionToggle(playerTab,"Notify on a priority target","notifyPriority")
    playerTab:CreateLabel("Use usernames or user IDs, separated by commas. Ignored players always win over priorities. Display names are not matched.")
    local selectedPlayer
    local selectedName
    local currentPlayers={}
    local playerPicker=playerTab:CreateDropdown({Name="Player in this server",Flag="RB_PlayerPicker",
        Options={"(choose a player)"},CurrentOption={"(choose a player)"},MultipleOptions=false,
        Callback=function(value)
            selectedName=type(value)=="table" and value[1] or value
            selectedPlayer=currentPlayers[selectedName]
        end})
    local function refreshPlayers(leaving)
        local names={"(choose a player)"}
        currentPlayers={}
        local sorted={}
        for _,other in Players:GetPlayers() do
            if other~=player and other~=leaving then table.insert(sorted,other.Name) currentPlayers[other.Name]=other end
        end
        table.sort(sorted)
        for _,name in ipairs(sorted) do table.insert(names,name) end
        playerPicker:Refresh(names)
        playerPicker:Set({currentPlayers[selectedName] and selectedName or names[1]})
        if targetPlayer==leaving then restorePosition() clearTarget() nextAttackAt=0 end
    end
    local function addSelected(key,cacheKey)
        if not selectedPlayer then Rayfield:Notify({Title="Player list",Content="Select a player first.",Duration=3}) return end
        if ragePlayerMatches(lists[cacheKey],selectedPlayer) then return end
        local text=state[key]
        if text:match("%S") then text=text..", " end
        widgets[key]:Set(text..string.format("%.0f",selectedPlayer.UserId))
    end
    playerTab:CreateButton({Name="Add selected to priority list",Callback=function()addSelected("priorityList","priority")end})
    playerTab:CreateButton({Name="Add selected to ignore list",Callback=function()addSelected("ignoreList","ignored")end})
    playerTab:CreateButton({Name="Clear both player lists",Callback=function()widgets.priorityList:Set("") widgets.ignoreList:Set("")end})
    refreshPlayers()
    table.insert(connections,Players.PlayerAdded:Connect(function()refreshPlayers()end))
    table.insert(connections,Players.PlayerRemoving:Connect(refreshPlayers))
    optionToggle(timingTab,"Use weapon firing cooldown","respectCooldown")
    optionNumber(timingTab,"Requests per burst","shotsPerBurst",1,5,1,"")
    optionNumber(timingTab,"Pause after each burst","burstPauseMs",0,2000,25,"ms")
    timingTab:CreateLabel("Requests remain limited to one per Heartbeat. Burst pauses and weapon cooldowns share the same scheduler; requests are not confirmed hits.")
    timingTab:CreateLabel("The source interval is 0.5 ms with weapon cooldown pacing off. Roblox frame rate and the server determine the resulting firing rate.")
    statusTab:CreateLabel("The on-screen status toggle is here. Counters report requests sent locally, not damage accepted by the server.")



    local function path(root, names)
        for _, name in names do
            root = root:FindFirstChild(name)
            if not root then error("Missing ragebot module: " .. table.concat(names, ".")) end
        end
        return root
    end
    local loaded, failure = pcall(function()
        fighterController=require(path(player.PlayerScripts,{"Controllers","FighterController"}))
        local utility=require(path(RS,{"Modules","Utility"}))
        local enums=require(path(RS,{"Modules","EnumLibrary"}))
        local useItem=path(RS,{"Remotes","Replication","Fighter","UseItem"})
        assert(useItem:IsA("RemoteEvent"),"UseItem must be a RemoteEvent")
        assert(type(utility.EncodeCFrame)=="function","Utility.EncodeCFrame is unavailable")
        local function enumValue(name)
            local ok,value=pcall(function()return enums:ToEnum(name)end)
            if ok then return value end
        end
        local actions={light=enumValue("StartShooting"),heavy=enumValue("StartAiming"),reload=enumValue("StartReloading")}
        assert(actions.light~=nil,"StartShooting is unavailable")
        local animations={light=enumValue("AttackAnimation1") or enumValue("Attack1"),
            heavy=enumValue("HeavyAttackAnimation1") or enumValue("HeavyAttack1")}
        local spectate
        local controllers=player.PlayerScripts:FindFirstChild("Controllers")
        local module=controllers and controllers:FindFirstChild("SpectateController")
        if module then local ok,value=pcall(require,module) if ok then spectate=value end end
        local function getRoot(character)
            return character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("HRP"))
        end
        local function getPart(character)
            local names = state.part == "Body" and { "HitboxBody", "PhysicalHitboxBody", "UpperTorso", "Torso", "HumanoidRootPart", "HRP" }
                or (state.gunPacket=="Source" and state.preferred~="Melee" and {"Head","PhysicalHitboxHead","HitboxHead","HitboxHeadSmall"}
                    or { "PhysicalHitboxHead", "HitboxHead", "HitboxHeadSmall", "Head" })
            for _, name in names do
                local part = character:FindFirstChild(name, true)
                if part and part:IsA("BasePart") then return part end
            end
        end
        local function fighterFor(other)
            if other == player then return fighterController.LocalFighter end
            if type(fighterController.GetFighter) == "function" then
                local fighter = fighterController:GetFighter(other)
                if fighter then return fighter end
            end
            for _,fighter in pairs(fighterController.Objects or {}) do
                if fighter.Player==other then return fighter end
            end
        end
        local function immune(other, character)
            if character:FindFirstChildOfClass("ForceField") then return true end
            local fighter = fighterFor(other)
            local data = fighter and (fighter.Data or (fighter.Entity and fighter.Entity.Data))
            return data and data.IsInvincible == true
        end
        local function isEnemy(other)
            if other == player then return false end
            if not state.teamCheck then return true end
            local duel = spectate and spectate.CurrentDuelSubject
            if duel and type(duel.GetDueler) == "function" then
                local dueler = duel:GetDueler(player)
                local localTeam = dueler and dueler:Get("TeamID")
                if localTeam ~= nil then
                    for _, opponent in pairs(duel.Duelers or {}) do
                        if opponent.Player == other then
                            local otherTeam = opponent:Get("TeamID")
                            if otherTeam ~= nil then return localTeam ~= otherTeam end
                        end
                    end
                end
            end
            local localTeam, otherTeam = player:GetAttribute("TeamID"), other:GetAttribute("TeamID")
            if localTeam ~= nil and otherTeam ~= nil then return localTeam ~= otherTeam end
            if not player.Neutral and not other.Neutral and player.Team and player.Team == other.Team then return false end
            return not (other.Character and other.Character:GetAttribute("IsAlly") == true)
        end
        local function candidate(other, origin, params)
            if not isEnemy(other) then return end
            local rank=ragePlayerRank(state,lists,other)
            if rank==nil then return end
            local character = other.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if not humanoid or humanoid.Health <= 0 or immune(other, character) then return end
            local otherFighter=fighterFor(other)
            if otherFighter then
                if otherFighter.Entity and type(otherFighter.Entity.IsAlive)=="function" and not otherFighter.Entity:IsAlive() then return end
                if type(otherFighter.Get)=="function" and otherFighter:Get("IsSpectating")==true then return end
            end
            if state.skipDeflect then
                local equipped = otherFighter and otherFighter.EquippedItem
                local model = equipped and equipped.ViewModel
                if model and (model.Name == "Katana" or model.Name == "Chainsaw") and type(equipped._attack_cooldown) == "number"
                    and equipped._attack_cooldown > tick() then return end
            end
            local root, part = getRoot(character), getPart(character)
            if not root or not part then return end
            if featurePack and not featurePack:qualifies(other,part) then return end
            local distance = (root.Position - origin).Magnitude
            if distance > state.range or (part.Position - origin).Magnitude < 0.01 then return end
            if state.wallCheck then
                local hit = workspace:Raycast(origin, part.Position - origin, params)
                if hit and not hit.Instance:IsDescendantOf(character) then return end
            end
            local cross
            if state.limitFOV or state.priority=="Crosshair" then
                local camera=workspace.CurrentCamera
                if not camera then return end
                local point,onScreen=camera:WorldToViewportPoint(part.Position)
                if not onScreen or point.Z<=0 then return end
                cross=(Vector2.new(point.X,point.Y)-camera.ViewportSize/2).Magnitude
                if state.limitFOV and cross>state.fovRadius then return end
            end
            local score=state.priority=="Health" and humanoid.Health or (state.priority=="Crosshair" and cross or distance)
            if state.priority=="Flagged" and ((featurePack and featurePack.suspects[other]) or other:GetAttribute("Hacker")==true) then
                score-=1000000 rank+=0.5
            end
            return part, score, distance, rank
        end
        local function chooseTarget(root)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            local excluded = { player.Character }
            if workspace.CurrentCamera then table.insert(excluded, workspace.CurrentCamera) end
            params.FilterDescendantsInstances = excluded
            local candidates={}
            for _, other in Players:GetPlayers() do
                local part,score,distance,rank=candidate(other,root.Position,params)
                if part then table.insert(candidates,{player=other,part=part,score=score,distance=distance,rank=rank}) end
            end
            local best=chooseRankedRageTarget(candidates,targetPlayer,state.sticky)
            if best then return best.player,best.part end
        end
        local function ammo(item, key)
            if not item or type(item.Get) ~= "function" then return end
            local value = item:Get(key)
            return type(value) == "number" and value or nil
        end
        local function available(item)
            if not item then return false end
            local count = ammo(item, "Ammo")
            return count == nil or count > 0 or (ammo(item, "AmmoReserve") or 0) > 0
        end
        local function equipGun(fighter, time)
            local preferred = state.preferred == "Melee" and 3 or (state.preferred == "Secondary" and 2 or 1)
            local items = fighter.Items or {}
            local desiredSlot = preferred
            local desired = items[preferred]
            local alternate = items[preferred == 1 and 2 or 1]
            if preferred~=3 and state.autoSwitch and alternate then
                local empty = desired and ammo(desired, "Ammo") == 0
                local alternateLoaded = (ammo(alternate, "Ammo") or 0) > 0
                if not available(desired) or (empty and alternateLoaded) then
                    desiredSlot, desired = preferred == 1 and 2 or 1, alternate
                end
            end
            -- The supplied source exposes LocalFighter.EquippedItem/EquipItem but
            -- does not require an Items array. Reassert that slot once per second.
            if not desired and items[1]==nil and items[2]==nil and items[3]==nil then
                if equipFighter~=fighter or requestedSlot~=preferred or time-lastEquip>=1 then
                    assert(type(fighter.EquipItem)=="function","Local fighter EquipItem is missing.")
                    fighter:EquipItem(preferred)
                    lastEquip,requestedSlot,equipFighter=time,preferred,fighter
                    return nil,"Equipping slot "..preferred
                end
                if time-lastEquip<0.1 then return nil,"Waiting for equipped item" end
                return fighter.EquippedItem,"Waiting for equipped item"
            end
            if not desired then return nil, "No item found in the selected weapon slot" end
            if fighter.EquippedItem ~= desired then
                finishShooting()
                if time - lastEquip >= 0.25 then
                    assert(type(fighter.EquipItem) == "function", "Local fighter EquipItem is missing.")
                    fighter:EquipItem(desiredSlot)
                    lastEquip = time
                end
                return nil, "Equipping " .. tostring(desired.Name or desiredSlot)
            end
            return desired
        end

        local function exclusions(other)
            local params=RaycastParams.new()
            params.FilterType=Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances={player.Character,other.Character,workspace.CurrentCamera}
            params.RespectCanCollide=true
            params.IgnoreWater=true
            return params
        end
        local function attackPart(other,base)
            if state.part~="Random" or math.random(1,2)==1 then return base end
            return other.Character:FindFirstChild("HitboxBody",true)
                or other.Character:FindFirstChild("UpperTorso",true)
                or other.Character:FindFirstChild("Torso",true) or getRoot(other.Character) or base
        end
        local function choosePose(other,part)
            local root=getRoot(other.Character)
            if not root then return end
            local params=exclusions(other)
            if state.positionMode~="Clear offsets" then
                local function valid(point)
                    if not ragePositionAllowed(state,point,root.Position) then return end
                    local segment=point-part.Position
                    if segment.Magnitude>0.001 and not workspace:Raycast(part.Position,segment,params) then
                        return CFrame.lookAt(point,part.Position)*CFrame.Angles(math.rad(180),0,0)
                    end
                end
                if state.positionMode=="Random radius" then
                    for _=1,5 do
                        local angle=math.random()*math.pi*2
                        local radius=state.minRadius+math.random()*(state.maxRadius-state.minRadius)
                        local height=state.minHeight+math.random()*(state.maxHeight-state.minHeight)
                        local pose=valid(root.Position+Vector3.new(math.cos(angle)*radius,height,math.sin(angle)*radius))
                        if pose then return pose end
                    end
                else
                    local pose=valid(root.CFrame:PointToWorldSpace(Vector3.new(0,0,state.behindDistance)))
                    if pose then return pose end
                end
                -- Validate the source's fallback as well as the requested offset.
                return valid(root.Position+Vector3.new(0,2,2))
            end
            for _,offset in {Vector3.new(0,1,2),Vector3.new(0,1,-2),Vector3.new(2,1,0),Vector3.new(-2,1,0),Vector3.new(0,3,0)} do
                local point=(root.CFrame*CFrame.new(offset)).Position
                local segment=point-part.Position
                if segment.Magnitude>0.001 and not workspace:Raycast(part.Position,segment,params) then
                    return CFrame.lookAt(point,part.Position)
                end
            end
        end
        local function makePlan(item,other,part,root)
            local melee=state.preferred=="Melee"
            local heavy=melee and state.meleeAttack=="Heavy"
            local kind=heavy and "heavy" or "light"
            local pose=root.CFrame
            if state.pointBlank then pose=choosePose(other,part) end
            if not pose then return nil,"No clear near-target attack position" end
            local objectID=item:Get("ObjectID")
            if objectID==nil then return nil,"Equipped item has no ObjectID" end
            local meta=melee and animations[kind] or nil
            if melee and meta==nil then return nil,"Melee animation enum is unavailable: "..kind end
            local action=actions[kind]
            if action==nil then return nil,"Weapon action enum is unavailable: "..kind end
            local cf=part.CFrame
            local origin=pose.Position
            if (part.Position-origin).Magnitude<0.001 then return nil,"Attack origin is too close to the target center" end
            local hit={}
            hit[utf8.char(0)]=utility:EncodeCFrame(CFrame.lookAt(origin,part.Position))
            hit[utf8.char(1)]=utility:EncodeCFrame(cf)
            hit[utf8.char(2)]=part
            local aimedPos=part.Position
            if not melee and state.gunPacket=="Source" then
                aimedPos+=Vector3.new((math.random()-0.5)*0.1,(math.random()-0.5)*0.1,(math.random()-0.5)*0.1)
            end
            hit[utf8.char(3)]=utility:EncodeCFrame(cf:ToObjectSpace(CFrame.new(aimedPos)))
            if not melee and state.gunPacket=="Legacy" and item.Name=="Revolver" then hit[utf8.char(4)]=true end
            local payload={[utf8.char(1)]=hit}
            if melee then payload[utf8.char(2)]=meta
            elseif state.gunPacket=="Legacy" and (item.IsRaycast==true or (item.Info and item.Info.IsRaycast==true)) then payload[utf8.char(2)]=true end
            return {item=item,other=other,part=part,pose=pose,origin=origin,payload=payload,
                objectID=objectID,action=action,melee=melee,heavy=heavy}
        end
        local function executePlan(plan,root)
            if state.pointBlank then
                pendingRestore={root=root,character=player.Character,cframe=root.CFrame,
                    linear=root.AssemblyLinearVelocity,angular=root.AssemblyAngularVelocity}
                root.CFrame=plan.pose
            end
            -- Keep the existing silent-aim hook from replacing this fully planned envelope.
            shootingItem=plan.item
            local sent,reason=pcall(useItem.FireServer,useItem,plan.objectID,plan.action,plan.payload,nil)
            shootingItem=nil
            if not sent then restorePosition() error(reason,0) end
            sentCount+=1
            if plan.melee then directMeleeCount+=1 end
            if featurePack then
                local ok,reason=pcall(featurePack.onShot,featurePack,plan.origin,plan.part.Position)
                if not ok then warn("[Ragebot feedback] "..tostring(reason)) end
            end
            message=(plan.melee and (plan.heavy and "Heavy melee" or "Light melee") or "Gun")
                .." request sent: "..sentCount.." | target: "..plan.other.Name.." (hits unconfirmed)"
        end
        local function step()
            -- Restoration also runs here if rendering is throttled or no render frame occurred.
            restorePosition()
            if not state.enabled then pause("Off") return end
            if featurePack and featurePack.state.freecam then pause("Paused: freecam") return end
            if Input:GetFocusedTextBox() then pause("Paused: text input focused") return end
            if state.holdV and not Input:IsKeyDown(Enum.KeyCode.V) then pause("Hold V to run") return end
            local root=getRoot(player.Character)
            local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if not root or not humanoid or humanoid.Health<=0 then pause("Waiting for your character") return end
            local time=now()
            -- Do not repeat target scans, raycasts or encoding while an attack is rate-limited.
            if time<nextAttackAt then return end
            if featurePack and not featurePack.state.autoShoot then pause("Auto shoot is OFF in Rage Extras") return end
            local fighter=fighterFor(player)
            if not fighter then pause("Waiting for local fighter") return end
            if not targetPlayer or not targetPart or not targetPart.Parent or time>=nextScan then
                local previous,previousPart=targetPlayer,targetPart
                targetPlayer,targetPart=chooseTarget(root)
                nextScan=time+state.scanMs/1000
                if targetPlayer~=previous or targetPart~=previousPart then
                    targetReadyAt=time+state.reactionMs/1000
                    burstCount,burstItem,burstTarget=0,nil,nil
                    if state.notifyPriority and targetPlayer and ragePlayerMatches(lists.priority,targetPlayer) and time-lastPriorityNotice>=1 then
                        lastPriorityNotice=time
                        Rayfield:Notify({Title="Ragebot priority",Content="Targeting "..targetPlayer.Name,Duration=3})
                    end
                end
            end
            if not targetPart then message="No eligible target" nextAttackAt=time+0.1 return end
            -- Revalidate cached ownership, character and protection state before every action.
            local part=candidate(targetPlayer,root.Position,exclusions(targetPlayer))
            if not part then clearTarget() message="Target became ineligible" return end
            targetPart=part
            if time<targetReadyAt then message="Waiting for target reaction delay" nextAttackAt=targetReadyAt return end
            local item,status=equipGun(fighter,time)
            if not item then message=status return end
            local melee=state.preferred=="Melee"
            if state.respectCooldown and item.Get and item:Get("IsReloading")==true then
                message="Waiting for reload" nextAttackAt=time+0.05 return
            end
            if not melee and ammo(item,"Ammo")==0 then
                if state.autoReload and (ammo(item,"AmmoReserve") or 0)>0 and time-lastReload>=0.75 then
                    local id=item:Get("ObjectID")
                    local reloadKind=enumValue("Reload")
                    if id~=nil and actions.reload~=nil and reloadKind~=nil then
                        useItem:FireServer(id,actions.reload,{[utf8.char(1)]=reloadKind,[utf8.char(2)]=reloadKind},nil)
                        lastReload=time
                    end
                end
                message="Waiting for gun ammo / reload" nextAttackAt=time+0.1 return
            end
            local plan,reason=makePlan(item,targetPlayer,attackPart(targetPlayer,targetPart),root)
            if not plan then message=reason nextAttackAt=time+0.1 return end
            -- No catch-up loop after a slow frame: at most one action is sent per Heartbeat.
            local multiplier=featurePack and featurePack.state.rapidFire and featurePack.state.rapidMultiplier or 1
            local interval=rageAttackDelay(state,item,multiplier)
            if burstItem~=item or burstTarget~=targetPlayer then
                burstCount,burstItem,burstTarget=0,item,targetPlayer
            end
            executePlan(plan,root)
            burstCount+=1
            local pause=0
            if burstCount>=state.shotsPerBurst then
                burstCount=0 burstTotal+=1
                pause=state.burstPauseMs/1000
            end
            nextAttackAt=time+math.max(interval,pause)
        end
        local first=Enum.RenderPriority.First and Enum.RenderPriority.First.Value or 0
        RunService:BindToRenderStep(restoreName,first,restorePosition)
        RunService:BindToRenderStep(renderName,Enum.RenderPriority.Last.Value+3,function()
            if alive and state.enabled and state.snapCamera and targetPart and targetPart.Parent then
                local camera=workspace.CurrentCamera
                if camera and (targetPart.Position-camera.CFrame.Position).Magnitude>0.001 then
                    camera.CFrame=CFrame.lookAt(camera.CFrame.Position,targetPart.Position)
                end
            end
        end)
        ready=true
        local busy=false
        table.insert(connections,RunService.Heartbeat:Connect(function(dt)
            if not alive or busy then return end
            busy=true
            local ok,reason=pcall(step)
            busy=false
            if not ok then
                state.enabled=false
                pause("Ragebot error: "..tostring(reason))
                widgets.enabled:Set(false)
                message="Ragebot error: "..tostring(reason)
                warn(message)
            end
            sinceLabel+=dt
            if sinceLabel>=0.2 then
                sinceLabel=0
                local text=message.." | Point-blank: "..(state.pointBlank and "ON" or "OFF")
                    .." | LOS: "..(state.wallCheck and "ON" or "OFF").." | source-2"
                if text~=lastLabel then lastLabel=text label:Set(text) end
                local info=string.format("Requests: %d | Completed bursts: %d\nTarget: %s | Next request: %.2fs\n%s",
                    sentCount,burstTotal,targetPlayer and targetPlayer.Name or "none",math.max(0,nextAttackAt-now()),message)
                if info~=lastDiagnostics then lastDiagnostics=info diagnosticLabel:Set(info) end
            end
        end))
    end)
    if not loaded then
        cleanup()
        label:Set("Unavailable: " .. tostring(failure))
        Rayfield:Notify({ Title = "Ragebot", Content = tostring(failure), Duration = 8 })
        return cleanup, nil
    end
    label:Set(message)
    table.insert(connections, Input.InputBegan:Connect(function(input, processed)
        if not Rayfield.supportsKeybinds and not processed and not Input:GetFocusedTextBox() and input.KeyCode == Enum.KeyCode.RightAlt then
            widgets.enabled:Set(not state.enabled)
        end
    end))
    local api = {}
    function api:setFeaturePack(value) featurePack=value end
    function api:getTarget() return targetPlayer,targetPart end
    function api:getDiagnostics()
        return {status=message,sent=sentCount,acceptedMelee=0,settling=false,holding=false,
            directMelee=directMeleeCount,meleeDispatch="Planned UseItem",pointBlank=state.pointBlank,
            wallCheck=state.wallCheck,revision="source-2",gunPacket=state.gunPacket,positionMode=state.positionMode,
            nextAttackAt=nextAttackAt,enabled=state.enabled,target=targetPlayer and targetPlayer.Name or nil,burstCount=burstCount,completedBursts=burstTotal}
    end
    function api:isActive() return alive and ready and state.enabled and targetPart ~= nil end
    function api:hasShotOverride() return self:isActive() and (shootingItem ~= nil or pendingAttack~=nil) end
    function api:export() return validateRageConfig(state) end
    function api:prepare(saved)
        local normalized = validateRageConfig(saved)
        return function()applySettings(normalized)end
    end
    return cleanup, api
end


local function installSkinChanger(window, Rayfield, player, dependencies)
    dependencies = dependencies or {}
    local RS = dependencies.replicatedStorage or game:GetService("ReplicatedStorage")
    local loadModule = dependencies.requireModule or require
    local tab = window:CreateTab("Skin Changer", 4483362458)
    local status = tab:CreateLabel("Loading skin catalog…")
    local patches, overrides = {}, {}
    local active, enabled = true, true
    local configAPI
    local constructingWeapon
    local function notify(message)
        Rayfield:Notify({ Title = "Skin Changer", Content = message, Duration = 6 })
    end
    local function cleanup()
        if not active then return end
        active = false
        table.clear(overrides)
        for index = #patches, 1, -1 do
            local patch = patches[index]
            -- Respect a later script that may have replaced this method.
            if patch.module[patch.key] == patch.wrapper then
                patch.module[patch.key] = patch.original
            end
        end
        table.clear(patches)
    end
    local function path(root, names)
        for _, name in names do
            root = root:FindFirstChild(name)
            if not root then error("Missing module path: " .. table.concat(names, ".")) end
        end
        return root
    end
    local function patch(module, key, factory)
        assert(type(module[key]) == "function", "Missing weapon method: " .. key)
        local original = module[key]
        local wrapper = factory(original)
        table.insert(patches, { module = module, key = key, original = original, wrapper = wrapper })
        module[key] = wrapper
    end
    local ok, reason = pcall(function()
        local cosmetics = loadModule(path(RS, { "Modules", "CosmeticLibrary" }))
        local enums = loadModule(path(RS, { "Modules", "EnumLibrary" }))
        local replicatedClass = loadModule(path(RS, { "Modules", "ReplicatedClass" }))
        local playerData = loadModule(path(player.PlayerScripts, { "Controllers", "PlayerDataController" }))
        local itemModule = path(player.PlayerScripts,
            { "Modules", "ClientReplicatedClasses", "ClientFighter", "ClientItem" })
        local clientItem = loadModule(itemModule)
        local viewModel = loadModule(path(itemModule, { "ClientViewModel" }))
        assert(type(cosmetics.Cosmetics) == "table", "CosmeticLibrary.Cosmetics is missing.")
        local dataKey = assert(replicatedClass:ToEnum("Data"), "Data enum is missing.")
        local skinKey = assert(replicatedClass:ToEnum("Skin"), "Skin enum is missing.")
        local nameKey = assert(replicatedClass:ToEnum("Name"), "Name enum is missing.")

        local cosmeticTypes={ "Skin", "Wrap", "Charm", "Finisher" }
        local enumKeys={ Skin=skinKey }
        for _,kind in { "Wrap", "Charm", "Finisher" } do
            local ok,key=pcall(function()return replicatedClass:ToEnum(kind)end)
            if ok then enumKeys[kind]=key end
        end
        local globalCatalog={ Wrap={}, Charm={}, Finisher={} }
        local catalog, weapons = {}, {}
        for name, info in pairs(cosmetics.Cosmetics) do
            if type(name)=="string" and type(info)=="table" and globalCatalog[info.Type] and not name:find("MISSING_",1,true) then
                table.insert(globalCatalog[info.Type],name)
            end
            if type(name) == "string" and type(info) == "table" and info.Type == "Skin"
                and type(info.ItemName) == "string" and not name:find("MISSING_", 1, true) then
                if not catalog[info.ItemName] then
                    catalog[info.ItemName] = {}
                    table.insert(weapons, info.ItemName)
                end
                table.insert(catalog[info.ItemName], name)
            end
        end
        for _,list in pairs(globalCatalog) do table.sort(list) end
        table.sort(weapons)
        assert(#weapons > 0, "No weapon skins with Type=Skin and ItemName were found.")
        for _, list in pairs(catalog) do table.sort(list) end
        local function skinData(name)
            local record = table.clone(assert(cosmetics.Cosmetics[name], "Unknown skin: " .. name))
            record.Name = name
            record.Type = record.Type or "Skin"
            record.Seed = math.random(1, 1000000)
            local enumOK, enum = pcall(function() return enums:ToEnum(name) end)
            if enumOK and enum ~= nil then record.Enum, record.ObjectID = enum, enum end
            return record
        end
        local function selection(weapon)
            if active and enabled then return overrides[weapon] end
        end
        local function localItem(item)
            return item and item.ClientFighter and item.ClientFighter.Player == player
        end
        local function rewriteReference(reference, selected, weapon, replaceName)
            assert(type(reference) == "table", "Unexpected weapon reference format.")
            -- Copy only the branches being changed, leaving replicated data untouched.
            local copy = table.clone(reference)
            local key = copy[dataKey] ~= nil and dataKey or (copy.Data ~= nil and "Data" or dataKey)
            local originalData = copy[key]
            assert(originalData == nil or type(originalData) == "table", "Unexpected weapon Data format.")
            local data = originalData and table.clone(originalData) or {}
            copy[key] = data
            if selected.skin ~= nil then
                local field=key=="Data" and "Skin" or skinKey
                data[field]=selected.skin and table.clone(selected.skin) or nil
                if replaceName then data[key=="Data" and "Name" or nameKey]=selected.skin and selected.skin.Name or weapon end
            end
            for _,kind in { "Wrap", "Charm", "Finisher" } do
                if selected[kind]~=nil then
                    local field=key=="Data" and kind or assert(enumKeys[kind],kind.." enum unavailable")
                    data[field]=selected[kind] and table.clone(selected[kind]) or nil
                end
            end
            return copy
        end
        patch(playerData, "GetWeaponData", function(original)
            return function(self, weapon, ...)
                local result = table.pack(original(self, weapon, ...))
                local selected = selection(weapon)
                if selected and type(result[1]) == "table" then
                    result[1] = table.clone(result[1])
                    if selected.skin~=nil then result[1].Skin = selected.skin and table.clone(selected.skin) or nil end
                    for _,kind in { "Wrap", "Charm", "Finisher" } do
                        if selected[kind]~=nil then result[1][kind]=selected[kind] and table.clone(selected[kind]) or nil end
                    end
                end
                return table.unpack(result, 1, result.n)
            end
        end)
        patch(clientItem, "_CreateViewModel", function(original)
            return function(self, reference, ...)
                local selected = localItem(self) and selection(self.Name)
                if not selected then return original(self, reference, ...) end
                local previous = constructingWeapon
                constructingWeapon = self.Name
                local result = table.pack(pcall(function(...)
                    return original(self, rewriteReference(reference, selected, self.Name, true), ...)
                end, ...))
                constructingWeapon = previous
                if not result[1] then error(result[2], 0) end
                return table.unpack(result, 2, result.n)
            end
        end)
        patch(viewModel, "new", function(original)
            return function(reference, item, ...)
                local weapon = constructingWeapon or (item and item.Name)
                local selected = localItem(item) and selection(weapon)
                if selected then reference = rewriteReference(reference, selected, weapon, false) end
                return original(reference, item, ...)
            end
        end)

        for _,kind in { "Wrap", "Charm" } do
            local method="Get"..kind
            if type(viewModel[method])=="function" then
                patch(viewModel,method,function(original)
                    return function(self,...)
                        local item=self.ClientItem
                        local selected=localItem(item) and selection(item.Name)
                        if selected and selected[kind]~=nil then return selected[kind] or nil end
                        return original(self,...)
                    end
                end)
            end
        end
        local selectedWeapon, selectedSkin, selectedType = weapons[1], "Use equipped skin", "Skin"
        local skinDropdown
        local function skinOptions(weapon,kind)
            kind=kind or selectedType
            local list = { "Use equipped skin", "No skin", "Random" }
            for _, name in (kind=="Skin" and catalog[weapon] or globalCatalog[kind]) or {} do table.insert(list, name) end
            return list
        end
        local function refreshNotice(message)
            status:Set(message .. " Switch to another weapon and back to rebuild its model.")
            -- The supplied source uses this local data notification to refresh inventory UI.
            local current = playerData.CurrentData
            if current and type(current.Replicate) == "function" then
                local refreshed, refreshError = pcall(function() current:Replicate("WeaponInventory") end)
                if not refreshed then warn("[Skin Changer] Inventory refresh: " .. tostring(refreshError)) end
            end
        end
        local enableWidget = tab:CreateToggle({ Name = "Enable skin overrides", CurrentValue = true, Flag = "SC_Enabled",
            Callback = function(value)
                enabled = value
                refreshNotice(value and "Overrides enabled." or "Overrides disabled.")
            end })
        local typeWidget = tab:CreateDropdown({Name="Cosmetic type",Options=cosmeticTypes,CurrentOption={"Skin"},MultipleOptions=false,Flag="SC_Type",
            Callback=function(value)
                selectedType=type(value)=="table" and value[1] or value
                selectedSkin="Use equipped skin"
                if skinDropdown then skinDropdown:Refresh(skinOptions(selectedWeapon)) skinDropdown:Set({selectedSkin}) end
            end})
        local weaponWidget = tab:CreateDropdown({ Name = "Weapon", Options = weapons, CurrentOption = { selectedWeapon },
            MultipleOptions = false, Flag = "SC_Weapon", Callback = function(value)
                local weapon = type(value) == "table" and value[1] or value
                if not catalog[weapon] then return end
                selectedWeapon, selectedSkin = weapon, "Use equipped skin"
                if skinDropdown then
                    skinDropdown:Refresh(skinOptions(weapon))
                    skinDropdown:Set({ selectedSkin })
                end
            end })
        skinDropdown = tab:CreateDropdown({ Name = "Skin / cosmetic", Options = skinOptions(selectedWeapon),
            CurrentOption = { selectedSkin }, MultipleOptions = false, Flag = "SC_Skin",
            Callback = function(value) selectedSkin = type(value) == "table" and value[1] or value end })
        local function apply()
            local name = selectedSkin
            local key=selectedType=="Skin" and "skin" or selectedType
            if not enumKeys[selectedType] then notify(selectedType.." is unavailable in this game's replicated schema.") return end
            local selected=overrides[selectedWeapon] or {}
            if name == "Use equipped skin" then
                selected[key]=nil
            elseif name == "No skin" then
                selected[key]=false
            else
                if name == "Random" then
                    local list=selectedType=="Skin" and catalog[selectedWeapon] or globalCatalog[selectedType]
                    if #list==0 then notify("No matching cosmetics found.") return end
                    name=list[math.random(1,#list)]
                end
                local info=cosmetics.Cosmetics[name]
                if not info or info.Type~=selectedType or (selectedType=="Skin" and info.ItemName~=selectedWeapon) then
                    notify("Select a compatible cosmetic.") return
                end
                selected[key]=skinData(name)
            end
            overrides[selectedWeapon]=next(selected) and selected or nil
            refreshNotice(selectedWeapon.." | "..selectedType..": "..tostring(name)..(enabled and "." or " (overrides disabled)."))
        end
        tab:CreateButton({ Name = "Apply selected cosmetic", Callback = apply })
        tab:CreateButton({ Name = "Apply a random cosmetic", Callback = function()
            selectedSkin = "Random"
            skinDropdown:Set({ "Random" })
            apply()
        end })
        tab:CreateButton({ Name = "Reset this weapon", Callback = function()
            overrides[selectedWeapon] = nil
            selectedSkin = "Use equipped skin"
            skinDropdown:Set({ selectedSkin })
            refreshNotice(selectedWeapon .. " restored to its equipped skin.")
        end })
        tab:CreateButton({ Name = "Reset all skins", Callback = function()
            table.clear(overrides)
            refreshNotice("All weapons restored to their equipped skins.")
        end })
        configAPI = {}
        function configAPI:export()
            local saved = { enabled = enabled, selectedWeapon = selectedWeapon,
                selectedSkin = selectedSkin, selectedType=selectedType, overrides = {} }
            for weapon, selected in pairs(overrides) do
                local record={cosmetics={}}
                if selected.skin~=nil then record.name=selected.skin and selected.skin.Name or "" record.seed=selected.skin and selected.skin.Seed or nil end
                for _,kind in { "Wrap", "Charm", "Finisher" } do
                    if selected[kind]~=nil then record.cosmetics[kind]={name=selected[kind] and selected[kind].Name or "",seed=selected[kind] and selected[kind].Seed or nil} end
                end
                saved.overrides[weapon]=record
            end
            return saved
        end
        function configAPI:prepare(saved)
            assert(type(saved) == "table" and type(saved.enabled) == "boolean"
                and type(saved.overrides) == "table", "Invalid skin config.")
            local importedType=saved.selectedType or "Skin"
            assert(table.find(cosmeticTypes,importedType),"Invalid saved cosmetic type.")
            assert(type(saved.selectedWeapon) == "string" and catalog[saved.selectedWeapon], "Saved weapon is unavailable.")
            assert(type(saved.selectedSkin) == "string"
                and table.find(skinOptions(saved.selectedWeapon,importedType), saved.selectedSkin), "Saved skin selection is unavailable.")
            local staged = {}
            for weapon, record in pairs(saved.overrides) do
                assert(type(weapon)=="string" and catalog[weapon] and type(record)=="table","Invalid saved weapon override.")
                local selected={}
                local function decode(kind,entry)
                    assert(type(entry)=="table" and type(entry.name)=="string","Invalid saved cosmetic.")
                    assert(enumKeys[kind],"Saved cosmetic type is unavailable.")
                    if entry.name=="" then return false end
                    local info=cosmetics.Cosmetics[entry.name]
                    assert(info and info.Type==kind and (kind~="Skin" or info.ItemName==weapon),"Saved cosmetic unavailable for "..weapon)
                    assert(type(entry.seed)=="number" and entry.seed>=1 and entry.seed<=1000000 and entry.seed%1==0,"Invalid cosmetic seed.")
                    local data=skinData(entry.name) data.Seed=entry.seed return data
                end
                if record.name~=nil then selected.skin=decode("Skin",record) end
                assert(record.cosmetics==nil or type(record.cosmetics)=="table","Invalid saved cosmetic map.")
                for kind,entry in pairs(record.cosmetics or {}) do
                    assert(kind=="Wrap" or kind=="Charm" or kind=="Finisher","Unsupported saved cosmetic type.")
                    selected[kind]=decode(kind,entry)
                end
                if next(selected) then staged[weapon]=selected end
            end
            local savedEnabled, savedWeapon, savedSkin, savedType = saved.enabled, saved.selectedWeapon, saved.selectedSkin, importedType
            -- Validate the complete config before applying any overrides or changing controls.
            return function()
                table.clear(overrides)
                for weapon, selected in pairs(staged) do overrides[weapon] = selected end
                enabled = savedEnabled
                enableWidget:Set(savedEnabled)
                typeWidget:Set({savedType})
                weaponWidget:Set({ savedWeapon })
                skinDropdown:Set({ savedSkin })
                refreshNotice("Skin config loaded.")
            end
        end
        status:Set("Ready: " .. #weapons .. " weapons. Choose a weapon and skin, apply, then switch weapons.")
    end)
    if not ok then
        cleanup()
        status:Set("Skin changer unavailable: " .. tostring(reason))
        notify(tostring(reason))
    end
    return cleanup, configAPI
end




local function installFireRate(window,ui,player)
    local RS=game:GetService("ReplicatedStorage")
    local Run=game:GetService("RunService")
    local state={rapidFire=false,rapidMultiplier=2,autoShoot=true,freecam=false}
    local tab=window:CreateTab("Fire Rate")
    local status=window:CreateTab("Fire Rate Status"):CreateLabel("Checking weapon fire-rate data…")
    local alive=true
    local records=setmetatable({},{__mode="k"})
    local fields={"ShootCooldown","QuickShotCooldown","BurstCooldown","ShootBurstCooldown"}
    local itemLibrary,gun,fighter
    local originalStart,wrapper
    local patchedCount=0
    local function load(root,names)
        for _,name in ipairs(names)do root=root and root:FindFirstChild(name)end
        if not root then return end
        local ok,value=pcall(require,root)
        if ok and type(value)=="table"then return value end
    end
    itemLibrary=load(RS,{"Modules","ItemLibrary"})
    gun=load(player.PlayerScripts,{"Modules","ItemTypes","Gun"})
    fighter=load(player.PlayerScripts,{"Controllers","FighterController"})
    local function restore()
        for object,properties in pairs(records)do
            for key,record in pairs(properties)do
                if object[key]==record.applied then object[key]=record.original end
            end
        end
        table.clear(records)
        patchedCount=0
    end
    local function refresh()
        if not alive then return end
        if not state.rapidFire then
            restore()
            status:Set("Rapid fire off. Local weapon cooldown overrides are disabled.")
            return
        end
        local count=0
        for _,item in pairs(itemLibrary and itemLibrary.Items or {})do
            if type(item)=="table"then
                for _,key in ipairs(fields)do
                    local value=item[key]
                    if type(value)=="number" and value==value and value>=0 then
                        local properties=records[item]
                        if not properties then properties={} records[item]=properties end
                        local record=properties[key]
                        if not record then record={original=value} properties[key]=record end
                        record.applied=math.max(0.001,record.original/state.rapidMultiplier)
                        item[key]=record.applied
                        count+=1
                    end
                end
            end
        end
        patchedCount=count
        status:Set(string.format("Multiplier: %.1fx | Cooldown fields: %d | Native gun hook: %s\nLocal fire-rate changes remain subject to server limits.",
            state.rapidMultiplier,count,wrapper and "ready" or "unavailable"))
    end
    if gun and type(gun.StartShooting)=="function"then
        originalStart=gun.StartShooting
        wrapper=function(self,...)
            local localFighter=fighter and ((fighter.GetFighter and fighter:GetFighter(player)) or fighter.LocalFighter)
            local owner=self.ClientFighter
            local localItem=(localFighter and localFighter.EquippedItem==self) or (owner and (owner.Player==player or owner.IsLocalPlayer==true))
            if not alive or not state.rapidFire or not localItem or type(self.Info)~="table"then return originalStart(self,...)end
            local info=self.Info
            local saved={}
            for _,key in ipairs(fields)do
                if type(info[key])=="number"then
                    local original=records[info] and records[info][key]
                    local adjusted=math.max(0.001,(original and original.original or info[key])/state.rapidMultiplier)
                    saved[key]={before=info[key],adjusted=adjusted}
                    info[key]=adjusted
                end
            end
            local result=table.pack(pcall(originalStart,self,...))
            for key,record in pairs(saved)do if info[key]==record.adjusted then info[key]=record.before end end
            if not result[1]then error(result[2],0)end
            return table.unpack(result,2,result.n)
        end
        gun.StartShooting=wrapper
    end
    local enabled=tab:CreateToggle({Name="Enable rapid fire",Flag="RF_Enabled",CurrentValue=false,Callback=function(value)state.rapidFire=value refresh()end})
    local multiplier=tab:CreateSlider({Name="Fire-rate multiplier",Flag="RF_Multiplier",Range={1,10},Increment=0.5,Suffix="x",CurrentValue=2,Callback=function(value)
        state.rapidMultiplier=value refresh()
    end})
    tab:CreateLabel("Applies to local weapon cooldowns and the ragebot's request interval. Actual firing rate depends on the game server.")
    tab:CreateButton({Name="Reset fire rate",Callback=function()enabled:Set(false) multiplier:Set(2)end})
    local accumulated=0
    local connection=Run.Heartbeat:Connect(function(dt)
        accumulated+=dt
        if state.rapidFire and accumulated>=0.25 then accumulated=0 refresh()end
    end)
    local api={state=state,suspects={}}
    function api:qualifies(_,part)return part~=nil end
    function api:onShot()end
    function api:export()return {enabled=state.rapidFire,multiplier=state.rapidMultiplier}end
    function api:prepare(saved)
        assert(type(saved)=="table" and type(saved.enabled)=="boolean","Invalid rapid-fire config")
        assert(type(saved.multiplier)=="number" and saved.multiplier==saved.multiplier and saved.multiplier>=1 and saved.multiplier<=10
            and ((saved.multiplier-1)*2)%1==0,"Invalid fire-rate multiplier")
        local on,value=saved.enabled,saved.multiplier
        return function()enabled:Set(false) multiplier:Set(value) enabled:Set(on)end
    end
    function api:getDiagnostics()return {fields=patchedCount,hook=wrapper~=nil}end
    local function cleanup()
        if not alive then return end
        alive=false state.rapidFire=false connection:Disconnect()
        restore()
        if gun and wrapper and gun.StartShooting==wrapper then gun.StartShooting=originalStart end
    end
    refresh()
    return cleanup,api
end



local function createNamedConfigStore(options)
    local fs, json = options.fs, options.json
    local scope = tostring(options.gameId) .. "_" .. tostring(options.userId)
    local directory = "SimpleHubConfigs/" .. scope
    local persistent = true
    for _, key in { "isfolder", "makefolder", "isfile", "writefile", "readfile", "listfiles", "delfile" } do
        if type(fs[key]) ~= "function" then persistent = false end
    end
    local memory = options.memory
    memory[scope] = memory[scope] or {}
    local session = memory[scope]
    local store = { persistent = persistent, directory = directory }
    local function nameCheck(name)
        assert(type(name) == "string" and #name >= 1 and #name <= 40
            and name:match("^[%w_-]+$"), "Use 1–40 letters, numbers, underscores or hyphens for the config name.")
        return name
    end
    local function ensureDirectory()
        if not fs.isfolder("SimpleHubConfigs") then fs.makefolder("SimpleHubConfigs") end
        if not fs.isfolder(directory) then fs.makefolder(directory) end
    end
    local function filePath(name) return directory .. "/" .. nameCheck(name) .. ".json" end
    function store:save(name, settings)
        nameCheck(name)
        local encoded = json.encode({ version = 1, scope = scope, settings = settings })
        if not persistent then session[name] = encoded return end
        ensureDirectory()
        local path = filePath(name)
        local previous = fs.isfile(path) and fs.readfile(path) or nil
        local ok, message = pcall(function()
            fs.writefile(path, encoded)
            assert(fs.readfile(path) == encoded, "Saved config could not be verified.")
        end)
        if not ok then
            -- Preserve an existing config if a failed write can be rolled back.
            local restored = pcall(function()
                if previous then fs.writefile(path, previous)
                elseif fs.isfile(path) then fs.delfile(path) end
            end)
            error(tostring(message) .. (restored and "" or " Previous file could not be restored."), 0)
        end
    end
    function store:load(name)
        nameCheck(name)
        local encoded
        if persistent then
            local path = filePath(name)
            assert(fs.isfile(path), "Config does not exist: " .. name)
            encoded = fs.readfile(path)
        else
            encoded = session[name]
            assert(encoded, "Config does not exist: " .. name)
        end
        assert(#encoded <= 262144, "Config is too large.")
        local document = json.decode(encoded)
        assert(type(document) == "table" and document.version == 1, "Unsupported config format/version.")
        assert(document.scope == scope, "This config belongs to another experience or account.")
        assert(type(document.settings) == "table", "Config settings are missing.")
        return document.settings
    end
    function store:delete(name)
        nameCheck(name)
        if persistent then
            local path = filePath(name)
            assert(fs.isfile(path), "Config does not exist: " .. name)
            fs.delfile(path)
        else
            assert(session[name], "Config does not exist: " .. name)
            session[name] = nil
        end
    end
    function store:list()
        local names = {}
        if persistent then
            ensureDirectory()
            for _, path in fs.listfiles(directory) do
                local name = path:gsub("\\", "/"):match("([^/]+)%.json$")
                if name and not path:gsub("\\", "/"):find("/_meta/",1,true)
                    and #name <= 40 and name:match("^[%w_-]+$") then table.insert(names, name) end
            end
        else
            for name in session do table.insert(names, name) end
        end
        table.sort(names)
        return names
    end
    function store:setAutoload(name)
        if name ~= nil then nameCheck(name) self:load(name) end
        if persistent then
            ensureDirectory()
            local meta=directory.."/_meta"
            if not fs.isfolder(meta) then fs.makefolder(meta) end
            local path=meta.."/autoload.json"
            if name then fs.writefile(path,json.encode({version=1,scope=scope,name=name}))
            elseif fs.isfile(path) then fs.delfile(path) end
        else
            memory.__autoload=memory.__autoload or {}
            memory.__autoload[scope]=name
        end
    end
    function store:getAutoload()
        if persistent then
            local path=directory.."/_meta/autoload.json"
            if not fs.isfile(path) then return end
            local encoded=fs.readfile(path)
            assert(#encoded<=4096,"Autoload metadata is too large.")
            local decoded=json.decode(encoded)
            assert(type(decoded)=="table" and decoded.version==1 and decoded.scope==scope,"Invalid autoload metadata.")
            return nameCheck(decoded.name)
        end
        return memory.__autoload and memory.__autoload[scope]
    end
    return store
end



local function installConfigUI(window, Rayfield, store, capture, prepare)
    local tab = window:CreateTab("Configs", 4483362458)
    local mode = store.persistent and ("Files: " .. store.directory)
        or "Session only: this executor does not provide all required file APIs."
    tab:CreateLabel(mode)
    local status = tab:CreateLabel("Choose a name, then Save. Load restores all saved settings.")
    local autoloadLabel=tab:CreateLabel("Autoload: none")
    local name = "default"
    local input = tab:CreateInput({ Name = "Config name", CurrentValue = name,
        PlaceholderText = "e.g. main or practice", RemoveTextAfterFocusLost = false,
        Flag = "CFG_Name", Callback = function(value)
            name = tostring(value):match("^%s*(.-)%s*$")
        end })
    local dropdown = tab:CreateDropdown({ Name = "Saved configs", Options = { "(none saved)" },
        CurrentOption = { "(none saved)" }, MultipleOptions = false, Flag = "CFG_List",
        Callback = function(value)
            local selected = type(value) == "table" and value[1] or value
            if selected and selected ~= "(none saved)" then
                name = selected
                input:Set(selected)
            end
        end })
    local function refresh(preferred)
        local names = store:list()
        if #names == 0 then names = { "(none saved)" } end
        dropdown:Refresh(names)
        if preferred and table.find(names, preferred) then dropdown:Set({ preferred })
        else dropdown:Set({ names[1] }) end
    end
    local function run(action)
        return function()
            local ok, message = pcall(action)
            if not ok then
                status:Set("Config error: " .. tostring(message))
                Rayfield:Notify({ Title = "Configs", Content = tostring(message), Duration = 7 })
            end
        end
    end
    tab:CreateButton({ Name = "Save config (overwrite if it exists)", Callback = run(function()
        local savedName = name
        store:save(savedName, capture())
        status:Set("Saved " .. savedName .. (store.persistent and " to file." or " for this session only."))
        refresh(savedName)
    end) })
    tab:CreateButton({ Name = "Load config", Callback = run(function()
        local savedName = name
        local commit = prepare(store:load(savedName))
        commit()
        status:Set("Loaded " .. savedName .. ". Switch weapons to refresh loaded skins.")
    end) })
    tab:CreateButton({ Name = "Delete config", Callback = run(function()
        local deletedName = name
        store:delete(deletedName)
        if store:getAutoload()==deletedName then store:setAutoload(nil) autoloadLabel:Set("Autoload: none") end
        status:Set("Deleted " .. deletedName .. ".")
        refresh()
    end) })
    tab:CreateButton({ Name = "Refresh config list", Callback = run(function() refresh(name) end) })
    tab:CreateButton({Name="Set selected config as autoload",Callback=run(function()
        prepare(store:load(name))
        store:setAutoload(name)
        autoloadLabel:Set("Autoload: "..name)
    end)})
    tab:CreateButton({Name="Remove autoload",Callback=run(function()
        store:setAutoload(nil) autoloadLabel:Set("Autoload: none")
    end)})
    run(function()autoloadLabel:Set("Autoload: "..(store:getAutoload() or "none"))end)()
    run(function() refresh(name) end)()
end




local environment=type(getgenv)=="function" and getgenv() or _G
local runtime=environment.__SimpleHubRuntime
if runtime and runtime.cleanup then runtime.cleanup()end
runtime={cleanups={},active=true}
environment.__SimpleHubRuntime=runtime
local function cleanup()
    if not runtime.active then return end
    runtime.active=false
    for index=#runtime.cleanups,1,-1 do
        local ok,reason=pcall(runtime.cleanups[index])
        if not ok then warn("[simple.gg cleanup] "..tostring(reason))end
    end
    if runtime.ui then runtime.ui:Destroy()end
end
runtime.cleanup=cleanup
local success,startupError=xpcall(function()
    if not game:IsLoaded()then game.Loaded:Wait()end
    local player=assert(game:GetService("Players").LocalPlayer,"simple.gg must run on the client")
    assert(type(loadstring)=="function","The executor must support loadstring")
    local source=game:HttpGet("https://raw.githubusercontent.com/ryanonthehub/simple.gg/refs/heads/main/Milenium.lua")
    local chunk,compileError=loadstring(source)
    assert(chunk,compileError)
    local ui=createMileniumUI(chunk())
    runtime.ui=ui
    ui:OnUnload(cleanup)
    local window=ui:CreateWindow()
    local session=window:CreateTab("Session")
    local status=session:CreateLabel("Starting simple.gg…")
    session:CreateButton({Name="Unload simple.gg",Callback=cleanup})
    session:CreateLabel("Right Shift opens/closes the menu. Feature keys are under Settings → Keybinds. Ragebot defaults to RightAlt.")
    local rateAPI,rageAPI,skinAPI
    local function install(name,callback)
        status:Set("Loading "..name.."…")
        task.wait()
        local ok,dispose,api=pcall(callback)
        if not ok then
            ui:Notify({Title="simple.gg",Content=name..": "..tostring(dispose),Duration=8})
            return nil
        end
        if dispose then table.insert(runtime.cleanups,dispose)end
        return api
    end
    rateAPI=install("fire-rate controls",function()return installFireRate(window,ui,player)end)
    rageAPI=install("ragebot",function()return installRagebot(window,ui,player)end)
    if rageAPI and rateAPI then rageAPI:setFeaturePack(rateAPI)end
    skinAPI=install("skin catalog",function()return installSkinChanger(window,ui,player)end)
    window:CreateTab("Skin Info"):CreateLabel("Apply a cosmetic, then switch to another weapon and back to rebuild the model. Overrides are local and do not change server ownership or purchases.")
    environment.__SimpleHubConfigMemory=environment.__SimpleHubConfigMemory or {}
    local http=game:GetService("HttpService")
    local store=createNamedConfigStore({gameId=game.GameId,userId=player.UserId,memory=environment.__SimpleHubConfigMemory,
        fs={isfolder=isfolder,makefolder=makefolder,isfile=isfile,writefile=writefile,readfile=readfile,listfiles=listfiles,delfile=delfile},
        json={encode=function(value)return http:JSONEncode(value)end,decode=function(value)return http:JSONDecode(value)end}})
    local function capture()
        return {format="SimpleHub",version=1,ragebot=rageAPI and rageAPI:export() or nil,
            rapidFire=rateAPI and rateAPI:export() or nil,skins=skinAPI and skinAPI:export() or nil,
            keybinds=ui:ExportKeybinds(),appearance=ui:ExportAppearance()}
    end
    local function prepare(saved)
        assert(type(saved)=="table" and saved.format=="SimpleHub" and saved.version==1,"Choose a simple.gg config")
        local commits={}
        local apis={ragebot=rageAPI,rapidFire=rateAPI,skins=skinAPI}
        for _,key in ipairs({"rapidFire","ragebot","skins"})do
            if saved[key]~=nil then
                local api=assert(apis[key],"Cannot load unavailable feature: "..key)
                table.insert(commits,api:prepare(saved[key]))
            end
        end
        table.insert(commits,ui:PrepareKeybinds(saved.keybinds))
        table.insert(commits,ui:PrepareAppearance(saved.appearance))
        return function()for _,commit in ipairs(commits)do commit()end end
    end
    installConfigUI(window,ui,store,capture,prepare)
    local loaded,reason=pcall(function()
        local name=store:getAutoload()
        if name then prepare(store:load(name))()end
    end)
    if not loaded then ui:Notify({Title="Config autoload",Content=tostring(reason),Duration=7})end
    ui:ApplyStartupVisibility()
    status:Set("simple.gg loaded. Ragebot: "..(rageAPI and "ready" or "unavailable")
        .." | Fire rate: "..(rateAPI and "ready" or "unavailable").." | Skins: "..(skinAPI and "ready" or "unavailable"))
end,function(reason)return debug.traceback(tostring(reason),2)end)
if not success then
    warn("[simple.gg] "..tostring(startupError))
    if runtime.ui then runtime.ui:Notify({Title="Startup error",Content=tostring(startupError),Duration=10})end
    cleanup()
end
