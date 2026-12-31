local BODY, HEAD = "ws_stinger_armor", "ws_stinger_helm"
local RADIUS, DAMAGE = 3, 20

local function can_sting(owner, target, attacker)
    if target == owner or not target:IsValid() or target:HasTag("player")
        or target:HasTag("structure") or target:HasTag("wall")
        or target:HasTag("INLIMBO") or target:HasTag("companion") then
        return false
    end
    local c = target.components
    if not c.combat or not c.health or c.health:IsDead()
        or (c.follower and c.follower.leader == owner) then
        return false
    end
    -- Other fights must not turn a neutral swarm against the wearer.
    if target:HasTag("bee") and target ~= attacker and c.combat.target ~= owner then
        return false
    end
    return owner.components.combat:CanTarget(target)
end

local function retaliate(owner, data)
    if not data or not data.attacker or data.attacker == owner or data.redirected
        or owner._ws_stinging or not owner.components.combat then
        return
    end
    local gear = owner._ws_gear
    if not gear or not (gear[BODY] or gear[HEAD]) then return end
    local damage = gear[BODY] and gear[HEAD] and 2 * DAMAGE or DAMAGE
    owner._ws_stinging = true
    local x, y, z = owner.Transform:GetWorldPosition()
    for _, target in ipairs(TheSim:FindEntities(x, y, z, RADIUS)) do
        if can_sting(owner, target, data.attacker) then
            target.components.combat:GetAttacked(owner, damage)
        end
    end
    owner._ws_stinging = nil
end

local function hat(owner, on)
    local anim = owner.AnimState
    local function display(layer, visible)
        if visible then anim:Show(layer) else anim:Hide(layer) end
    end
    if on then anim:OverrideSymbol("swap_hat", HEAD, "swap_hat")
    else anim:ClearOverrideSymbol("swap_hat") end
    display("HAT", on)
    display("HAIR_HAT", on)
    display("HAIR_NOHAT", not on)
    display("HAIR", not on)
    if owner:HasTag("player") then
        display("HEAD", not on)
        display("HEAD_HAIR", on)
        if TUNING.WATERPROOFNESS_SMALL then display("HAIRFRONT", not on) end
    end
end

local function equip(inst, owner)
    if inst.prefab == HEAD then hat(owner, true)
    else owner.AnimState:OverrideSymbol("swap_body", BODY, "swap_body") end
    if owner._ws_gear then
        owner._ws_gear[inst.prefab] = inst
        return
    end
    owner._ws_gear = { [inst.prefab] = inst }
    owner:ListenForEvent("attacked", retaliate)
    owner:ListenForEvent("blocked", retaliate)
    local x, y, z = owner.Transform:GetWorldPosition()
    for _, bee in ipairs(TheSim:FindEntities(x, y, z, 16, {"bee"})) do
        local combat = bee.components.combat
        if bee._ws_passive and combat and combat.target == owner then
            combat:SetTarget(nil)
        end
    end
end

local function unequip(inst, owner)
    if inst.prefab == HEAD then hat(owner, false)
    else owner.AnimState:ClearOverrideSymbol("swap_body") end
    local key = inst.prefab
    local function forget()
        local pieces = owner._ws_gear
        if not pieces or pieces[key] ~= inst then return end
        pieces[key] = nil
        if pieces[BODY] or pieces[HEAD] then return end
        owner._ws_gear = nil
        owner:RemoveEventCallback("attacked", retaliate)
        owner:RemoveEventCallback("blocked", retaliate)
        if owner ~= GetPlayer() then return end
        local x, y, z = owner.Transform:GetWorldPosition()
        for _, hive in ipairs(TheSim:FindEntities(x, y, z, 14, {"hive"})) do
            if hive._ws_skipped_near and hive.components.playerprox then
                hive._ws_skipped_near = nil
                hive.components.playerprox.isclose = nil
            end
        end
    end
    -- Armor can break before the hit event is dispatched. Do not lose that hit.
    if inst.components.armor.condition <= 0 then owner:DoTaskInTime(0, forget)
    else forget() end
end

local function prefab(id)
    local function fn()
        local inst = CreateEntity()
        inst.entity:AddTransform()
        inst.entity:AddAnimState()
        MakeInventoryPhysics(inst)
        inst.AnimState:SetBank(id)
        inst.AnimState:SetBuild(id)
        inst.AnimState:PlayAnimation("anim")
        if rawget(_G, "MakeInventoryFloatable") then MakeInventoryFloatable(inst, "idle_water", "anim") end
        inst:AddComponent("inspectable")
        inst:AddComponent("inventoryitem")
        inst.components.inventoryitem.atlasname = "images/inventoryimages/"..id..".xml"
        inst:AddComponent("armor")
        inst:AddComponent("equippable")
        local eq = inst.components.equippable
        if id == HEAD then
            inst:AddTag("hat")
            eq.equipslot = EQUIPSLOTS.HEAD
            inst.components.armor:InitCondition(TUNING.ARMOR_FOOTBALLHAT, TUNING.ARMOR_FOOTBALLHAT_ABSORPTION)
            if TUNING.WATERPROOFNESS_SMALL then
                inst:AddComponent("waterproofer")
                inst.components.waterproofer:SetEffectiveness(TUNING.WATERPROOFNESS_SMALL)
            end
        else
            inst:AddTag("wood")
            inst.components.inventoryitem.foleysound = "dontstarve/movement/foley/logarmour"
            eq.equipslot = EQUIPSLOTS.BODY
            inst.components.armor:InitCondition(750, 0.8)
        end
        eq:SetOnEquip(equip)
        eq:SetOnUnequip(unequip)
        return inst
    end
    return Prefab("common/inventory/"..id, fn, {Asset("ANIM", "anim/"..id..".zip")})
end
return prefab(BODY), prefab(HEAD)
