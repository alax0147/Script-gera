--// dupe corrigido - Projeto Delta
local target = "FlareGun"
local targetamount = 64
local phase, queued = ...
phase = phase or "merge"

while not game:IsLoaded() do task.wait(0.2) end

local replicatedstorage
repeat
    task.wait(0.2)
    replicatedstorage = game:GetService("ReplicatedStorage")
until replicatedstorage:FindFirstChild("Players")

local localplayer
while not localplayer do
    task.wait(0.2)
    localplayer = game:GetService("Players").LocalPlayer
end

local player
local refreshed = false
local start = os.clock()
while true do
    task.wait(0.2)
    local p = replicatedstorage.Players:FindFirstChild(localplayer.Name)
    local ds = p and p:FindFirstChild("Status") and p.Status:FindFirstChild("DataStore")
    if p then
        if (player and p ~= player) or (ds and ds:GetAttribute("TryingToLeave")) then refreshed = true end
        player = p
        if refreshed and ds and ds:GetAttribute("AllDataStoresLoaded") and not ds:GetAttribute("TryingToLeave") then break end
    else
        if player then refreshed = true end
        player = nil
    end
    if os.clock() - start > (queued and 60 or 15) then
        local timeout = os.clock() + 60
        repeat
            task.wait(0.2)
            player = replicatedstorage.Players:FindFirstChild(localplayer.Name)
        until (player and player:FindFirstChild("Status") and player.Status:FindFirstChild("DataStore")
            and player.Status.DataStore:GetAttribute("AllDataStoresLoaded")
            and not player.Status.DataStore:GetAttribute("TryingToLeave"))
            or os.clock() > timeout
        break
    end
end

if not (player and player:FindFirstChild("Status") and player.Status:FindFirstChild("DataStore")) then
    print("[dupe] player data nao carregou, abortando")
    return
end

local datastore = player.Status.DataStore
local inventory = player:WaitForChild("Inventory")
local vault = player:WaitForChild("VaultStorage"):WaitForChild("Inventory")
local remotes = replicatedstorage:WaitForChild("Remotes")
local inventorymove = remotes:WaitForChild("InventoryMove")
local vendor = remotes:WaitForChild("Vendor")
local teleportservice = game:GetService("TeleportService")
local itemslist = replicatedstorage:FindFirstChild("ItemsList")
local targetitem = itemslist and itemslist:FindFirstChild(target)
if not targetitem then
    print("[dupe] item alvo nao encontrado: " .. tostring(target))
    return
end
local itemprops = targetitem:FindFirstChild("ItemProperties")
if not itemprops then
    print("[dupe] ItemProperties nao encontrado")
    return
end
local stacksize = tonumber(itemprops:GetAttribute("StackSize"))
task.wait(0.5)

if phase == "merge" then
    local moved = 0
    while true do
        local vitem = vault:FindFirstChild(target)
        if not vitem then break end
        local vamt = tonumber(vitem:GetAttribute("Amount")) or 0
        local placed = false
        if stacksize and vamt > 0 then
            for _, f in pairs(inventory:GetDescendants()) do
                if f.Name == "Inventory" and f.Parent.Name ~= "Bandoiler" then
                    for _, item in pairs(f:GetChildren()) do
                        if item.Name == target and (tonumber(item:GetAttribute("Amount")) or 0) + vamt <= stacksize then
                            local fromfolder, fromslot = vitem.Parent, vitem:GetAttribute("Slot")
                            local tofolder, toslot = item.Parent, item:GetAttribute("Slot")
                            inventorymove:FireServer(fromslot, toslot, fromfolder, tofolder)
                            repeat task.wait(0.05) until vitem.Parent ~= fromfolder or (tonumber(vitem:GetAttribute("Amount")) or 0) <= 0
                            moved += vamt
                            placed = true
                            break
                        end
                    end
                end
                if placed then break end
            end
        end
        if not placed then
            local folder, slot
            for _, f in pairs(inventory:GetDescendants()) do
                if f.Name == "Inventory" and f.Parent.Name ~= "Bandoiler" then
                    local cap, prefix = 0
                    for k, v in pairs(f:GetAttributes()) do
                        if type(v) == "number" then cap, prefix = v, k break end
                    end
                    local used = {}
                    for _, c in pairs(f:GetChildren()) do used[c:GetAttribute("Slot")] = true end
                    for i = 1, cap do
                        if not used[prefix .. i] then folder, slot = f, prefix .. i break end
                    end
                    if slot then break end
                end
            end
            if not slot then
                print("[dupe] inventory full, abortando merge")
                break
            end
            local fromfolder, fromslot = vitem.Parent, vitem:GetAttribute("Slot")
            inventorymove:FireServer(fromslot, slot, fromfolder, folder)
            repeat task.wait(0.05) until vitem.Parent == folder and vitem:GetAttribute("Slot") == slot
            moved += vamt > 0 and vamt or 1
        end
    end
    print("merged", moved, target)

    local total = 0
    for _, d in pairs(inventory:GetDescendants()) do
        if d.Name == target then total += tonumber(d:GetAttribute("Amount")) or 1 end
    end
    for _, c in pairs(vault:GetChildren()) do
        if c.Name == target then total += tonumber(c:GetAttribute("Amount")) or 1 end
    end
    print("total", total)
    if targetamount > 0 and total >= targetamount then
        print("[dupe] alvo atingido, seguindo para rollback")
        -- não retorna, continua para preparar o rollback
    end
end

local folders = {}
for _, d in pairs(inventory:GetDescendants()) do
    if d.Name == "Inventory" then folders[#folders + 1] = d end
end
local root, first
for _, f in pairs(folders) do
    if f.Parent.Name ~= "Bandoiler" or f.Parent.Parent == inventory then
        for _, c in pairs(f:GetChildren()) do
            if c.Name == "Bandoiler" then
                local sub = c:FindFirstChild("Inventory")
                if sub and sub:FindFirstChild("Bandoiler") then root = c break end
                first = first or c
            end
        end
        if root then break end
    end
end
local node = root or first
local depth, chainset, lastnode, loose = 0, {}, nil, {}
while node do
    depth += 1
    chainset[node] = true
    lastnode = node
    local sub = node:FindFirstChild("Inventory")
    node = sub and sub:FindFirstChild("Bandoiler")
end
for _, f in pairs(folders) do
    for _, c in pairs(f:GetChildren()) do
        local sub = c:FindFirstChild("Inventory")
        if c.Name == "Bandoiler" and not chainset[c] and sub and #sub:GetChildren() == 0 then loose[#loose + 1] = c end
    end
end
print("setup", depth, #loose)

while depth < 70 or #loose < 5 do
    local item
    if depth < 70 and #loose > 0 then
        item = table.remove(loose, 1)
    else
        local before = {}
        for _, d in pairs(inventory:GetDescendants()) do
            if d.Name == "Bandoiler" then before[d] = true end
        end
        local blaze = workspace:FindFirstChild("Blaze", true)
        if not blaze then
            print("[dupe] vendor Blaze nao encontrado")
            break
        end
        vendor:InvokeServer({ Vendor = blaze, Action = "Selling", ItemName = "Bandoiler" })
        local t = os.clock()
        repeat
            task.wait(0.05)
            for _, d in pairs(inventory:GetDescendants()) do
                if d.Name == "Bandoiler" and not before[d] then item = d break end
            end
        until item or os.clock() - t > 2
        if not item then
            print("[dupe] nao conseguiu comprar Bandoiler")
            break
        end
    end
    if depth < 70 then
        if lastnode then
            local folder = lastnode:FindFirstChild("Inventory")
            inventorymove:FireServer(item:GetAttribute("Slot"), "ChestRig1", item.Parent, folder)
            repeat task.wait(0.05) until item.Parent == folder and item:GetAttribute("Slot") == "ChestRig1"
        end
        lastnode = item
        depth += 1
    else
        loose[#loose + 1] = item
    end
end

local nextphase = "deposit"
if phase == "deposit" then
    local total = 0
    for _, d in pairs(inventory:GetDescendants()) do
        if d.Name == target then total += tonumber(d:GetAttribute("Amount")) or 1 end
    end
    for _, c in pairs(vault:GetChildren()) do
        if c.Name == target then total += tonumber(c:GetAttribute("Amount")) or 1 end
    end
    local need = targetamount > 0 and targetamount - total or nil

    local moved = 0
    for _, f in pairs(inventory:GetDescendants()) do
        if f.Name == "Inventory" then
            for _, item in pairs(f:GetChildren()) do
                if item.Name == target and (not need or moved < need) then
                    local cap, prefix = 0
                    for k, v in pairs(vault:GetAttributes()) do
                        if type(v) == "number" then cap, prefix = v, k break end
                    end
                    local used = {}
                    for _, c in pairs(vault:GetChildren()) do used[c:GetAttribute("Slot")] = true end
                    local slot
                    for i = 1, cap do
                        if not used[prefix .. i] then slot = prefix .. i break end
                    end
                    if not slot then
                        print("[dupe] vault full")
                        break
                    end
                    local amt = tonumber(item:GetAttribute("Amount")) or 0
                    if stacksize and amt > 0 then
                        local moveamt = need and math.min(amt, need - moved) or amt
                        if moveamt < amt then
                            inventorymove:FireServer(item:GetAttribute("Slot"), slot, item.Parent, vault, moveamt)
                            repeat task.wait(0.05) until (tonumber(item:GetAttribute("Amount")) or 0) <= amt - moveamt
                        else
                            inventorymove:FireServer(item:GetAttribute("Slot"), slot, item.Parent, vault)
                            repeat task.wait(0.05) until item.Parent == vault and item:GetAttribute("Slot") == slot
                        end
                        moved += moveamt
                    else
                        inventorymove:FireServer(item:GetAttribute("Slot"), slot, item.Parent, vault)
                        repeat task.wait(0.05) until item.Parent == vault and item:GetAttribute("Slot") == slot
                        moved += amt > 0 and amt or 1
                    end
                end
            end
        end
    end
    print("deposited", moved, target)

    for i = 1, math.min(5, #loose) do
        local folder = lastnode:FindFirstChild("Inventory")
        inventorymove:FireServer(loose[i]:GetAttribute("Slot"), "ChestRig1", loose[i].Parent, folder)
        repeat task.wait(0.05) until loose[i].Parent == folder and loose[i]:GetAttribute("Slot") == "ChestRig1"
        lastnode = loose[i]
    end

    nextphase = "merge"
end

task.spawn(function()
    task.wait(1)
    queue_on_teleport(string.format('loadstring(readfile(%q))(%q, true)', "dupe.lua", nextphase))
    teleportservice:Teleport(game.PlaceId, localplayer)
end)