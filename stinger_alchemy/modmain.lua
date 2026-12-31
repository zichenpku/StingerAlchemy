local G = GLOBAL
local strings = G.STRINGS
local ingredient = G.Ingredient
PrefabFiles = { "ws_honey_recomposer", "ws_stinger_armor", "ws_stinger_gun" }
Assets = {}
local function icon(recipe)
    local stem = "images/inventoryimages/"..recipe.name
    table.insert(Assets, Asset("ATLAS", stem..".xml"))
    table.insert(Assets, Asset("IMAGE", stem..".tex"))
    recipe.atlas = G.resolvefilepath(stem..".xml")
end
strings.NAMES.WS_STINGER_HELM = "蜂刺头盔"
strings.RECIPE_DESC.WS_STINGER_HELM = "头上长刺，蜂群让路。"
strings.CHARACTERS.GENERIC.DESCRIBE.WS_STINGER_HELM = "它们大概只数了数我头上的刺。"
strings.NAMES.WS_STINGER_GUN = "蜂刺枪"
strings.RECIPE_DESC.WS_STINGER_GUN = "装填蜂刺，送它入梦。"
strings.CHARACTERS.GENERIC.DESCRIBE.WS_STINGER_GUN = "一根蜂刺，一场好梦。"


strings.NAMES.WS_HONEY_RECOMPOSER = "蜂蜜重组器"
strings.RECIPE_DESC.WS_HONEY_RECOMPOSER = "两根蜂刺，换一份甜头。"
strings.CHARACTERS.GENERIC.DESCRIBE.WS_HONEY_RECOMPOSER = "投进两根蜂刺就能得到蜂蜜。"
strings.NAMES.WS_STINGER_ARMOR = "蜂刺盔甲"
strings.RECIPE_DESC.WS_STINGER_ARMOR = "避开杀人蜂，挨打就反刺。"
strings.CHARACTERS.GENERIC.DESCRIBE.WS_STINGER_ARMOR = "杀人蜂会把我当成自己人。最好别动它们的巢。"

-- Base DS ships the component, but reserves its recipe for Wagstaff.
-- Fill in just that missing recipe without replacing any registered recipe.
if not G.rawget(G, "Common_Recipes") and not G.GetRecipe("transistor") then
    Recipe("transistor", { ingredient("goldnugget", 2), ingredient("cutstone", 1) },
        G.RECIPETABS.SCIENCE, G.TECH.SCIENCE_ONE)
end

local parts = {
    ingredient("transistor", 1), ingredient("cutstone", 1),
    ingredient("livinglog", 3), ingredient("stinger", 10),
}
-- The placer argument moves between DLCs. The registered recipe object
-- exposes the same field on all three versions.
local machine = Recipe("ws_honey_recomposer", parts, G.RECIPETABS.MAGIC, G.TECH.MAGIC_TWO)
machine.placer = "ws_honey_recomposer_placer"
icon(machine)
AddMinimapAtlas("images/inventoryimages/ws_honey_recomposer.xml")

local suit = Recipe("ws_stinger_armor", {
    ingredient("armorwood", 1), ingredient("stinger", 8),
}, G.RECIPETABS.WAR, G.TECH.SCIENCE_TWO)
icon(suit)
local helmet = Recipe("ws_stinger_helm", {
    ingredient("footballhat", 1), ingredient("stinger", 4),
}, G.RECIPETABS.WAR, G.TECH.SCIENCE_TWO)
icon(helmet)
local gun = Recipe("ws_stinger_gun", {
    ingredient("rope", 1), ingredient("purplegem", 1), ingredient("livinglog", 2),
}, G.RECIPETABS.WAR, G.TECH.MAGIC_THREE)
icon(gun)
local function protected(target)
    local inventory = target and target.components and target.components.inventory
    local body = inventory and inventory:GetEquippedItem(G.EQUIPSLOTS.BODY)
    local head = inventory and inventory:GetEquippedItem(G.EQUIPSLOTS.HEAD)
    return (body and body.prefab == "ws_stinger_armor") or (head and head.prefab == "ws_stinger_helm")
end

-- Only intercept spontaneous target selection. Explicit combat orders from
-- attacked bees and hives, including their calls for help, stay intact.
local proximityAlarm = false
AddPrefabPostInit("killerbee", function(bee)
    local combat = bee.components.combat
    local choose = combat and combat.targetfn
    if choose then
        local passiveCandidate
        combat.targetfn = function(...)
            local candidate, force = choose(...)
            passiveCandidate = nil
            if not protected(candidate) then
                if not combat.target then passiveCandidate = candidate end
                return candidate, force
            end
        end
        bee:ListenForEvent("newcombattarget", function(inst, data)
            -- Remember how pursuit began, so putting on armor can stop an
            -- incidental chase without erasing a deliberate provocation.
            inst._ws_passive = data and data.target ~= nil
                and (proximityAlarm or data.target == passiveCandidate) or nil
            passiveCandidate = nil
        end)
        bee:ListenForEvent("attacked", function(inst)
            inst._ws_passive = nil
        end)
    end
end)

-- A killer bee hive gives its children a target directly on proximity.
-- Keep its attack callback independent from this proximity check.
AddPrefabPostInit("wasphive", function(hive)
    local prox = hive.components.playerprox
    local near = prox and prox.onnear
    if near then
        prox:SetOnPlayerNear(function(inst, ...)
            if protected(G.GetPlayer()) then
                inst._ws_skipped_near = true
                return
            end
            inst._ws_skipped_near = nil
            proximityAlarm = true
            near(inst, ...)
            proximityAlarm = false
        end)
    end
end)
