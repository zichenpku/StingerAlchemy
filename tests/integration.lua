-- Run from the project directory with Lua 5.1, game data path and DLC number.
-- Use the installed game's Lua components. Simulate only engine services and
-- scene objects in memory. No world, settings or save files are written.
local root, dlc = assert(arg[1]), assert(tonumber(arg[2]))
local mod = "stinger_alchemy/"
package.path = root.."/DLC000"..dlc.."/scripts/?.lua;"..root.."/scripts/?.lua;"..package.path
local function noop() end
local function yes() return true end
local function no() return false end
local function loadmod(path) return assert(loadfile(mod..path))() end
require "class"
require "constants"
require "recipe"
require "prefabs"
package.loaded.tuning = {}
require "recipes"
local hooks, nearby, player, tasks, loot = {}, {}, nil, {}, {}
GLOBAL = _G
AddMinimapAtlas = function(p) assert(io.open(mod..p, "rb")):close() end
resolvefilepath = function(file) return file end
STRINGS = {NAMES={},RECIPE_DESC={},CHARACTERS={GENERIC={DESCRIBE={}}}}
ACTIONS = { HAMMER={}, GIVE={}, CHOP={} }
TUNING = { STACK_SIZE_MEDITEM=20, STACK_SIZE_SMALLITEM=40,
    ARMOR_FOOTBALLHAT=450,ARMOR_FOOTBALLHAT_ABSORPTION=.8,
    WATERPROOFNESS_SMALL=dlc>0 and .2 or nil }
MakeInventoryPhysics, MakeObstaclePhysics = noop, noop
ProfileStatsAdd, ProfileStatsSet = noop, noop
GetPlayer = function() return player end
function AddPrefabPostInit(name, f) hooks[name] = f end
TheSim = {}
function TheSim:FindEntities(x,y,z,r,tags)
    local result = {}
    for _, e in ipairs(nearby) do
        if e.distance <= r and (not tags or e:HasTag(tags[1])) then
            table.insert(result, e)
        end
    end
    return result
end
local function entity(name, distance)
    local e = {prefab=name, components={}, events={}, tags={}, distance=distance or 0}
    e.Transform = {GetWorldPosition=function() return 0,0,0 end, SetPosition=noop, SetScale=noop}
    e.AnimState = {SetBank=noop, SetBuild=noop, SetMultColour=noop, PlayAnimation=noop,
        PushAnimation=noop, OverrideSymbol=noop, ClearOverrideSymbol=noop,SetLightOverride=noop, Show=noop, Hide=noop,SetOrientation=noop}
    e.SoundEmitter = { PlaySound=noop }
    e.entity = {AddTransform=noop, AddAnimState=function() return e.AnimState end, AddSoundEmitter=noop,
        AddMiniMapEntity=function() return {SetIcon=noop} end}
    e.AddChild=noop
    function e:AddTag(t) self.tags[t]=true end
    function e:HasTag(t) return self.tags[t] end
    function e:IsValid() return not self.removed end
    function e:Remove() self.removed=true end
    function e:ListenForEvent(t,fn)
        self.events[t] = self.events[t] or {}
        table.insert(self.events[t], fn)
    end
    function e:RemoveEventCallback(t,fn)
        for i,f in ipairs(self.events[t] or {}) do
            if f==fn then table.remove(self.events[t],i) break end
        end
    end
    function e:PushEvent(t,data)
        for _,f in ipairs(self.events[t] or {}) do f(self,data) end
    end
    function e:DoTaskInTime(_,f) table.insert(tasks,function() f(self) end) end
    function e:AddComponent(id)
        local c
        if id=="inventoryitem" or id=="placer" then
            c={RemoveFromOwner=noop, SetOnDroppedFn=noop, SetOnPutInInventoryFn=noop}
        else
            c=require("components/"..id)(self)
        end
        if id=="lootdropper" then
            c.SpawnLootPrefab=function(_,kind) table.insert(loot,kind) end
            c.DropLoot=function() table.insert(loot,"salvage") end
        end
        self.components[id]=c
    end
    return e
end
CreateEntity = entity
function SpawnPrefab(name) return entity(name) end
loadmod("modinfo.lua")
assert(api_version==6 and not dst_compatible)
loadmod("modmain.lua")
local recipes=Common_Recipes or Recipes
assert(recipes.transistor)
local building = recipes.ws_honey_recomposer
local armor = recipes.ws_stinger_armor
assert(building.level.MAGIC==2 and building.placer=="ws_honey_recomposer_placer")
assert(armor.level.SCIENCE==2 and not armor.placer)
local function ingredients(recipe, expected)
    for _,i in ipairs(recipe.ingredients) do
        assert(expected[i.type]==i.amount, i.type)
        expected[i.type]=nil
    end
    assert(next(expected)==nil)
end
ingredients(building,{transistor=1,cutstone=1,livinglog=3,stinger=10})
ingredients(armor,{armorwood=1,stinger=8})
local machine, placer = loadmod("scripts/prefabs/ws_honey_recomposer.lua")
local suit, helm = loadmod("scripts/prefabs/ws_stinger_armor.lua")
local gun = loadmod("scripts/prefabs/ws_stinger_gun.lua")
assert(helm.name=="ws_stinger_helm" and gun.name=="ws_stinger_gun")
ingredients(recipes[helm.name],{footballhat=1,stinger=4})
ingredients(recipes[gun.name],{rope=1,purplegem=1,livinglog=2})
assert(recipes[helm.name].level.SCIENCE==2 and recipes[gun.name].level.MAGIC==3)
for _,a in ipairs(Assets) do assert(io.open(mod..a.file,"rb")):close() end
assert(placer.name==building.placer and placer.fn().components.placer)
assert(machine.name==building.product and suit.name==armor.product)
for _,prefab in ipairs({machine,suit,helm,gun}) do
    for _,a in ipairs(prefab.assets) do assert(io.open(mod..a.file,"rb")):close() end
end

player=entity("player")
player:AddTag("player")
local m=machine.fn()
local function give(item, count)
    local stack=entity(item)
    stack:AddComponent("inventoryitem")
    stack.components.stackable={stacksize=count or 1, Get=function(self)
        self.stacksize=self.stacksize-1
        return entity(item)
    end}
    m.components.trader:AcceptGift(player,stack)
    return stack
end
assert(m.components.trader.acceptnontradable)
assert(not give("rocks").removed and not m.pending and #loot==0)
assert(give("stinger",8).components.stackable.stacksize==7 and m.pending and #loot==0)
local save={}
m:OnSave(save)
m=machine.fn()
m:OnLoad(save)
assert(m.pending and give("stinger").removed and not m.pending and loot[1]=="honey")
for i=1,10 do give("stinger") end
assert(#loot==6 and not m.pending)
give("stinger")
m.components.workable.onfinish(m,player)
assert(loot[7]=="stinger" and loot[8]=="salvage" and m.removed)
print("DLC "..dlc..": recipes, placer, assets, trading, reload and demolition OK")

local gear=suit.fn()
gear.prefab=suit.name
local plate=gear.components.armor
assert(plate.condition==750 and plate.absorb_percent==0.8)
player.components.inventory={GetEquippedItem=function(self,slot)
    if slot==EQUIPSLOTS.HEAD then return self.head end
    assert(slot==EQUIPSLOTS.BODY)
    return self.body
end}
player.components.combat={CanTarget=yes}
player:AddTag("character")
local function wear()
    player.components.inventory.body=gear
    gear.components.equippable:Equip(player)
end
local function strip()
    gear.components.equippable:Unequip(player)
    player.components.inventory.body=nil
end
function gear:Remove() strip() self.removed=true end
local function mob(name, dist, tag)
    local e=entity(name,dist)
    if tag then e:AddTag(tag) end
    e.components.health={IsDead=no}
    e.total=0
    e.components.combat={GetAttacked=function(self,a,n)
        assert(a==player and (n==20 or n==40))
        e.total=e.total+n
    end}
    return e
end
local foe, other, far = mob("hound",1), mob("spider",2.99), mob("spider",3.01)
local ally, bee, hive = mob("pigman",1), mob("killerbee",2,"bee"), mob("wasphive",2,"structure")
ally.components.follower={leader=player}
hive:AddTag("hive")
nearby={player,foe,other,far,ally,bee,hive}
wear()
local function hit(amount)
    local left = plate:TakeDamage(amount,foe)
    player:PushEvent(left>0 and "attacked" or "blocked",{attacker=foe,damage=left})
    return left
end
assert(hit(100)==20 and plate.condition==670)
assert(foe.total==20 and other.total==20 and far.total==0 and ally.total==0)
assert(bee.total==0 and hive.total==0)
bee.components.combat.target=player
assert(hit(1)==0 and bee.total==20 and foe.total==40)
player:PushEvent("attacked",{attacker=foe, redirected=true})
player:PushEvent("attacked",{})
assert(foe.total==40)
strip()
player:PushEvent("attacked",{attacker=foe})
assert(foe.total==40)
wear()
hit(100)
assert(foe.total==60)
plate:SetCondition(1)
hit(100)
assert(gear.removed and foe.total==80)
for _,fn in ipairs(tasks) do fn() end
player:PushEvent("attacked",{attacker=foe})
assert(foe.total==80)
print("DLC "..dlc..": absorption, AOE, friendly exclusions, blocked, re-equip and break OK")

-- Instantiate the game's real killerbee and wasphive with stubbed rendering,
-- pathfinding and spawning. Exercise original attack and proximity callbacks.
gear=suit.fn()
gear.prefab=suit.name
TUNING.TOTAL_DAY_TIME=480
TUNING.BEE_HEALTH=100
MakeCharacterPhysics, MakeAmphibiousCharacterPhysics, MakePoisonableCharacter=noop,noop,noop
MakeSmallBurnableCharacter, MakeTinyFreezableCharacter, MakeFeedablePet=noop,noop,noop
MakeLargePropagator, MakeSnowCovered, Vector3=noop,noop,noop
GetWorldCollision, GetSeasonManager, GetWorld=noop,noop,noop
MakeLargeBurnable=function(i) i.components.burnable={SetOnIgniteFn=noop} end
package.loaded["stategraphs/SGbee"]={}
package.loaded["brains/killerbeebrain"]={}
package.loaded["brains/beebrain"]={}
local alarm
CreateEntity=function()
    local e=entity()
    e.entity.AddAnimState=function() return e.AnimState end
    e.entity.AddLightWatcher=noop
    e.entity.AddDynamicShadow=noop
    e.DynamicShadow={SetSize=noop}
    e.Transform.SetFourFaced=noop
    e.Physics={SetCollisionGroup=noop,ClearCollisionMask=noop,CollidesWith=noop}
    e.AnimState.SetRayTestOnBB=noop
    e.SetStateGraph,e.SetBrain=noop,noop
    e.IsAsleep=yes
    e.DoPeriodicTask=function() return {Cancel=noop} end
    local add=e.AddComponent
    function e:AddComponent(id)
        if id=="locomotor" then self.components[id]={EnableGroundSpeedMultiplier=noop,SetTriggersCreep=noop}
        elseif id=="health" then self.components[id]={IsDead=no,SetMaxHealth=noop}
        elseif id=="childspawner" then self.components[id]={SetMaxChildren=noop,
            ReleaseAllChildren=function(_,who,kind) assert(kind=="killerbee") alarm=who end}
        elseif id=="knownlocations" or id=="sleeper" or id=="tradable" then return
        else add(self,id) end
    end
    return e
end
local _, killer
local function gamefile(path)
    local f=loadfile(root.."/DLC000"..dlc.."/scripts/"..path..".lua") or
        assert(loadfile(root.."/scripts/"..path..".lua"))
    return f()
end
_, killer=gamefile("prefabs/bee")
local b=killer.fn()
b.prefab=killer.name
local c=b.components.combat
c.CanTarget=yes
c.SetTarget=function(self,target)
    if self.target~=target then
        self.target=target
        self.inst:PushEvent("newcombattarget",{target=target})
    end
end
FindEntity=function(inst,range,predicate) if predicate(player) then return player end end
hooks.killerbee(b)
c:TryRetarget()
assert(c.target==player)
nearby={b}
wear()
assert(not c.target, "an unprovoked chase must end on equip")
strip()
local h=gamefile("prefabs/wasphive").fn()
hooks.wasphive(h)
local prox=h.components.playerprox
wear()
c:TryRetarget()
assert(not c.target)
prox.isclose=true
prox.onnear(h)
assert(not alarm)
h.components.combat.onhitfn(h,player,1)
assert(alarm==player)
nearby={b,h}
b:PushEvent("attacked",{attacker=player})
assert(c.target==player)
strip()
assert(not prox.isclose)
wear()
assert(c.target==player)
strip()
alarm=nil
prox.onnear(h)
assert(alarm==player)
print("DLC "..dlc..": passive detection, hive alarm, direct retaliation and undressing OK")

local helmet=helm.fn()
helmet.prefab=helm.name
assert(helmet.components.armor.condition==450 and helmet.components.armor.absorb_percent==.8)
assert(helmet.components.equippable.equipslot==EQUIPSLOTS.HEAD)
if dlc>0 then assert(helmet.components.waterproofer.effectiveness==.2) end
local function onhead()
    player.components.inventory.head=helmet
    helmet.components.equippable:Equip(player)
end
local function offhead()
    helmet.components.equippable:Unequip(player)
    player.components.inventory.head=nil
end
local function pulse(expected)
    local before=foe.total
    player:PushEvent("attacked",{attacker=foe})
    assert(foe.total==before+expected,"wrong combined reaction")
end
nearby={foe,h}
c:SetTarget(nil)
onhead()
c:TryRetarget()
assert(not c.target)
alarm=nil
prox.onnear(h)
assert(not alarm)
pulse(20)
wear()
pulse(40)
strip()
pulse(20)
wear()
offhead()
pulse(20)
onhead()
pulse(40)
assert(#player.events.attacked==1)
strip()
offhead()
pulse(0)
c:TryRetarget()
assert(c.target==player)
print("DLC "..dlc..": hat, disguise, 20/40 damage, equip order and listener cleanup OK")

CreateEntity=entity
local function makegun()
    local g=gun.fn()
    g.prefab=gun.name
    return g
end
local g=makegun()
local function feed(id,n,expected)
    local item=entity(id)
    item:AddComponent("inventoryitem")
    item:AddComponent("stackable")
    item.components.stackable:SetStackSize(n)
    local ok=g.components.trader:AcceptGift(player,item)
    assert(ok==(expected>0))
    assert((item.removed and 0 or item.components.stackable:StackSize())==n-expected)
end
local function restore()
    local data={}
    local old=g._ws_rounds
    g:OnSave(data)
    g=makegun()
    g:OnLoad(data)
    assert(old==g._ws_rounds)
end
local victim=entity("victim")
local sleep,shots=0,0
victim.components.sleeper={AddSleepiness=function(self,amount,seconds)
    assert(amount==1 and seconds==15)
    sleep=sleep+amount
end}
victim.components.combat={CanBeAttacked=yes,SuggestTarget=noop,GetAttacked=function() error("unexpected damage") end}
victim.components.health={IsDead=no,DoDelta=function() error("unexpected HP change") end}
local last
MakeInventoryFloatable=noop
local dartPrefab=gamefile("prefabs/blowdart")
assert(dartPrefab.name=="blowdart_sleep")
SpawnPrefab=function(id)
    assert(id=="blowdart_sleep")
    shots=shots+1
    last=dartPrefab.fn()
    last.Physics={Stop=noop,SetMotorVel=noop}
    last.StartUpdatingComponent=noop
    last.StopUpdatingComponent=noop
    last.components.projectile.RotateToTarget=noop
    return last
end
local function fire(target)
    return g.components.weapon:LaunchProjectile(player,target or victim)
end
assert(g.components.weapon.damage==0 and not fire() and shots==0)
feed("rocks",8,0)
feed("stinger",3,3)
restore()
feed("stinger",20,7)
assert(g._ws_rounds==10)
feed("stinger",10,0)
restore()
assert(not fire(entity("rock")) and g._ws_rounds==10)
for i=1,10 do
    assert(fire() and g._ws_rounds==10-i)
    assert(last.components.projectile.owner==player)
    if i==4 then last.components.projectile:Miss(victim) else last.components.projectile:Hit(victim) end
    assert(last.removed)
end
assert(not fire() and shots==10 and sleep==9 and g:IsValid())
restore()
feed("stinger",1,1)
assert(fire() and g._ws_rounds==0)
last.components.projectile:Hit(victim)
assert(sleep==10)
feed("stinger",40,10)
assert(g._ws_rounds==10)
print("DLC "..dlc..": 10-shot magazine, partial refill, persistence, no HP damage, hit/miss, reloading OK")
