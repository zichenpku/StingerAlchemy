require "prefabutil"

local assets = {
    Asset("ANIM", "anim/ws_honey_recomposer.zip"),
}
local deps = { "honey", "stinger", "collapse_small" }

local function show_state(inst, shake)
    inst.AnimState:SetMultColour(1, inst.pending and 0.87 or 1, inst.pending and 0.62 or 1, 1)
    if shake then
        inst.AnimState:PlayAnimation(inst.pending and "hit_honey1" or "hit_idle")
        inst.AnimState:PushAnimation(inst.pending and "honey1" or "idle", true)
    else
        inst.AnimState:PlayAnimation(inst.pending and "honey1" or "idle", true)
    end
end

local function accept(inst)
    -- The trader component removes exactly one unit before calling onaccept.
    if inst.pending then
        inst.pending = false
        inst.components.lootdropper:SpawnLootPrefab("honey")
    else
        inst.pending = true
    end
    show_state(inst, true)
end

local function hammer(inst)
    if inst.pending then
        inst.pending = false
        inst.components.lootdropper:SpawnLootPrefab("stinger")
    end
    inst.components.lootdropper:DropLoot()
    local puff = SpawnPrefab("collapse_small")
    if puff then puff.Transform:SetPosition(inst.Transform:GetWorldPosition()) end
    inst.SoundEmitter:PlaySound("dontstarve/common/destroy_wood")
    inst:Remove()
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddMiniMapEntity():SetIcon("ws_honey_recomposer.tex")
    MakeObstaclePhysics(inst, 0.5)
    inst:AddTag("structure")
    inst.AnimState:SetBank("ws_honey_recomposer")
    inst.AnimState:SetBuild("ws_honey_recomposer")
    inst.pending = false
    show_state(inst)

    inst:AddComponent("inspectable")
    inst.components.inspectable:SetDescription(function(machine)
        return machine.pending and "已投入 1/2 根蜂刺。再给它一根！"
            or "已投入 0/2 根蜂刺。两根蜂刺能重组成一份蜂蜜。"
    end)
    inst:AddComponent("lootdropper")
    inst:AddComponent("trader")
    local trader = inst.components.trader
    -- RoG stingers lack the tradable component. Restrict acceptance locally.
    trader.acceptnontradable = true
    trader:SetAcceptTest(function(_, item)
        return item ~= nil and item.prefab == "stinger"
    end)
    trader.onaccept = accept

    inst:AddComponent("workable")
    inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
    inst.components.workable:SetWorkLeft(4)
    inst.components.workable:SetOnWorkCallback(function(machine) show_state(machine, true) end)
    inst.components.workable:SetOnFinishCallback(hammer)

    inst.OnSave = function(machine, data)
        data.ws_stinger = machine.pending or nil
    end
    inst.OnLoad = function(machine, data)
        machine.pending = data ~= nil and data.ws_stinger == true
        show_state(machine)
    end
    return inst
end

return Prefab("common/objects/ws_honey_recomposer", fn, assets, deps),
    MakePlacer("common/ws_honey_recomposer_placer", "ws_honey_recomposer", "ws_honey_recomposer", "idle")
