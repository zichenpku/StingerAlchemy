local NAME, CAPACITY = "ws_stinger_gun", 10
local DART = "blowdart_sleep"

local function count(inst, n)
    inst._ws_rounds = math.min(CAPACITY, math.max(0, math.floor(tonumber(n) or 0)))
end

local function reload(self, giver, item)
    if not item or not item:IsValid() or not self:CanAccept(item, giver) then return false end
    local stack = item.components.stackable
    local available = stack and stack:StackSize() or 1
    local amount = math.min(available, CAPACITY - self.inst._ws_rounds)
    if amount <= 0 then return false end
    if amount == available then
        item.components.inventoryitem:RemoveFromOwner(true)
        item:Remove()
    else
        stack:SetStackSize(available - amount)
    end
    count(self.inst, self.inst._ws_rounds + amount)
    if giver and giver.components.talker then
        giver.components.talker:Say(self.inst._ws_rounds.."/"..CAPACITY)
    end
    return true
end

local function ready(inst, target)
    return inst._ws_rounds > 0 and target ~= nil and target:IsValid()
        and target.components.sleeper ~= nil
        and not (target.components.health and target.components.health:IsDead())
end

-- Use the installed DLC's sleep effect without passing through combat damage
-- calculation. Damage bonuses must not turn a tranquilizer into a lethal shot.
local function impact(self, target)
    local dart, shooter = self.inst, self.owner
    self:Stop()
    dart.Physics:Stop()
    if shooter and shooter:IsValid() and target and target:IsValid()
        and target.components.sleeper and target.components.combat
        and not (target.components.health and target.components.health:IsDead())
        and target.components.combat:CanBeAttacked(shooter) then
        dart.components.weapon:OnAttack(shooter, target, dart)
    end
    if dart:IsValid() then dart:Remove() end
end

local function fire(self, attacker, target)
    local gun = self.inst
    if not ready(gun, target) then
        if gun._ws_rounds == 0 and attacker.components.talker then
            attacker.components.talker:Say("0/10")
        end
        return false
    end
    local dart = SpawnPrefab(DART)
    if not dart then return false end
    dart.persists = false
    dart.components.inventoryitem.canbepickedup = false
    local projectile = dart.components.projectile
    projectile.Hit = impact
    projectile:SetOnMissFn(function(shot) shot:Remove() end)
    local x, y, z = attacker.Transform:GetWorldPosition()
    dart.Transform:SetPosition(x, y + 1, z)
    count(gun, gun._ws_rounds - 1)
    projectile:Throw(attacker, target, attacker)
    return true
end

local function equip(inst, owner)
    owner.AnimState:OverrideSymbol("swap_object", NAME, "swap_object")
    owner.AnimState:Show("ARM_carry")
    owner.AnimState:Hide("ARM_normal")
end

local function unequip(inst, owner)
    owner.AnimState:ClearOverrideSymbol("swap_object")
    owner.AnimState:Hide("ARM_carry")
    owner.AnimState:Show("ARM_normal")
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    MakeInventoryPhysics(inst)
    inst.AnimState:SetBank(NAME)
    inst.AnimState:SetBuild(NAME)
    inst.AnimState:PlayAnimation("anim")
    if rawget(_G, "MakeInventoryFloatable") then MakeInventoryFloatable(inst, "idle_water", "anim") end
    inst:AddTag("blowdart")
    inst:AddTag("rangedweapon")
    count(inst, 0)
    inst:AddComponent("inventoryitem")
    inst.components.inventoryitem.atlasname = "images/inventoryimages/"..NAME..".xml"
    inst.displaynamefn = function(gun)
        return STRINGS.NAMES.WS_STINGER_GUN.." ("..gun._ws_rounds.."/10)"
    end
    inst:AddComponent("inspectable")
    inst.components.inspectable:SetDescription(function(gun)
        return "蜂刺 "..gun._ws_rounds.."/10。拿起蜂刺，右键点枪装填。"
    end)

    inst:AddComponent("trader")
    local trader = inst.components.trader
    trader.acceptnontradable = true
    trader:SetAcceptTest(function(gun, item)
        return item and item.prefab == "stinger" and gun._ws_rounds < CAPACITY
    end)
    trader.AcceptGift = reload

    inst:AddComponent("equippable")
    inst.components.equippable.equipslot = EQUIPSLOTS.HANDS
    inst.components.equippable:SetOnEquip(equip)
    inst.components.equippable:SetOnUnequip(unequip)
    inst:AddComponent("weapon")
    local weapon = inst.components.weapon
    weapon:SetDamage(0)
    weapon:SetRange(8, 10)
    weapon:SetCanAttack(ready)
    weapon:SetProjectile(DART)
    weapon.LaunchProjectile = fire
    inst.OnSave = function(gun, data) data.ws_rounds = gun._ws_rounds end
    inst.OnLoad = function(gun, data) count(gun, data and data.ws_rounds) end
    return inst
end

return Prefab("common/inventory/"..NAME, fn, {Asset("ANIM", "anim/"..NAME..".zip")}, {DART})
