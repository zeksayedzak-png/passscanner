-- ============================================
-- 🎮 GAMEPASS DEEP SCANNER - كل IDs وrbxassetid
-- للهاتف: loadstring(game:HttpGet(""))()
-- ============================================

local Players = game:GetService("Players")
local localPlayer = Players.LocalPlayer
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")

print("🎮 GAMEPASS DEEP SCANNER LOADING...")

-- قاعدة بيانات GamePasses
local GAMEPASS_DATABASE = {
    SHOP_GAMEPASSES = {},     -- GamePasses في المحلات
    STORE_GAMEPASSES = {},    -- GamePasses في المتاجر
    DIRECT_GAMEPASSES = {},   -- GamePasses مباشرة
    ALL_GAMEPASSES = {},      -- كل الـ GamePasses مع كل البيانات
    TOTAL_IDS = 0
}

-- البحث عن GamePasses في جميع أنحاء اللعبة
function SCAN_ALL_GAMEPASSES()
    print("🔍 Scanning for ALL GamePasses in the game...")
    
    -- إعادة تهيئة
    GAMEPASS_DATABASE = {
        SHOP_GAMEPASSES = {},
        STORE_GAMEPASSES = {},
        DIRECT_GAMEPASSES = {},
        ALL_GAMEPASSES = {},
        TOTAL_IDS = 0
    }
    
    local foundCount = 0
    
    -- 1. البحث في Workspace عن أي شيء متعلق بالـ GamePasses
    for _, obj in pairs(workspace:GetDescendants()) do
        -- أسماء تشير إلى GamePass
        local nameLower = obj.Name:lower()
        local isGamePassRelated = false
        
        -- التحقق من الكلمات المفتاحية
        local keywords = {
            "gamepass", "pass", "unlock", "premium", "vip", "pro",
            "buy", "purchase", "shop", "store", "gem", "premium",
            "exclusive", "special", "bundle", "pack", "offer"
        }
        
        for _, keyword in ipairs(keywords) do
            if nameLower:find(keyword) then
                isGamePassRelated = true
                break
            end
        end
        
        if isGamePassRelated then
            -- محاولة استخراج GamePass ID من الخصائص
            local gamepassId = nil
            local rbxassetids = {}
            
            -- البحث في الخصائص
            pcall(function()
                -- خاصية GamePassId
                if obj:FindFirstChild("GamePassId") then
                    gamepassId = obj.GamePassId.Value
                end
                
                -- خاصية PassId
                if obj:FindFirstChild("PassId") then
                    gamepassId = obj.PassId.Value
                end
                
                -- خاصية ID
                if obj:FindFirstChild("ID") then
                    gamepassId = obj.ID.Value
                end
                
                -- خاصية ProductId
                if obj:FindFirstChild("ProductId") then
                    gamepassId = obj.ProductId.Value
                end
            end)
            
            -- إذا لم يتم العثور على ID، نحاول البحث في النصوص
            if not gamepassId then
                if obj:IsA("TextLabel") or obj:IsA("TextButton") then
                    local text = obj.Text
                    if text then
                        local idMatch = string.match(text, "%d+")
                        if idMatch and #idMatch >= 6 then  -- GamePass IDs عادة تكون طويلة
                            gamepassId = tonumber(idMatch)
                        end
                    end
                end
            end
            
            -- جمع كل الـ rbxassetid داخل الـ GamePass
            local function scanForAssetIds(object)
                local assets = {}
                
                for _, child in pairs(object:GetDescendants()) do
                    -- MeshPart
                    if child:IsA("MeshPart") and child.MeshId ~= "" then
                        table.insert(assets, {
                            Type = "MeshPart",
                            Name = child.Name,
                            Id = child.MeshId
                        })
                    
                    -- SpecialMesh
                    elseif child:IsA("SpecialMesh") and child.MeshId ~= "" then
                        table.insert(assets, {
                            Type = "SpecialMesh", 
                            Name = child.Name,
                            Id = child.MeshId
                        })
                    
                    -- Decal/Texture
                    elseif (child:IsA("Decal") or child:IsA("Texture")) and child.Texture ~= "" then
                        table.insert(assets, {
                            Type = "Texture/Decal",
                            Name = child.Name,
                            Id = child.Texture
                        })
                    
                    -- Sound
                    elseif child:IsA("Sound") and child.SoundId ~= "" then
                        table.insert(assets, {
                            Type = "Sound",
                            Name = child.Name,
                            Id = child.SoundId
                        })
                    
                    -- ImageLabel/ImageButton
                    elseif (child:IsA("ImageLabel") or child:IsA("ImageButton")) and child.Image ~= "" then
                        table.insert(assets, {
                            Type = "GUI",
                            Name = child.Name,
                            Id = child.Image
                        })
                    end
                end
                
                return assets
            end
            
            local assetIds = scanForAssetIds(obj)
            
            -- إضافة إلى قاعدة البيانات
            local gamepassData = {
                Name = obj.Name,
                Type = obj.ClassName,
                Object = obj,
                GamePassId = gamepassId,
                AssetIds = assetIds,
                TotalAssets = #assetIds,
                Location = "Workspace",
                FullPath = obj:GetFullName()
            }
            
            table.insert(GAMEPASS_DATABASE.DIRECT_GAMEPASSES, gamepassData)
            table.insert(GAMEPASS_DATABASE.ALL_GAMEPASSES, gamepassData)
            foundCount = foundCount + 1
            GAMEPASS_DATABASE.TOTAL_IDS = GAMEPASS_DATABASE.TOTAL_IDS + #assetIds
            
            print("✅ Found GamePass Object: " .. obj.Name .. 
                  " | ID: " .. (gamepassId or "N/A") .. 
                  " | Assets: " .. #assetIds)
        end
    end
    
    -- 2. البحث في ReplicatedStorage عن محلات وأماكن شراء
    if game:FindFirstChild("ReplicatedStorage") then
        for _, obj in pairs(game.ReplicatedStorage:GetDescendants()) do
            local nameLower = obj.Name:lower()
            
            -- البحث عن محلات (Shops, Stores)
            if nameLower:find("shop") or nameLower:find("store") or 
               nameLower:find("market") or nameLower:find("vendor") then
                
                -- مسح كل المحتويات للعثور على GamePasses
                local gamepassesInShop = {}
                
                for _, item in pairs(obj:GetDescendants()) do
                    local itemNameLower = item.Name:lower()
                    if itemNameLower:find("gamepass") or itemNameLower:find("pass") or
                       itemNameLower:find("unlock") or itemNameLower:find("premium") then
                        
                        local gamepassId = nil
                        local assetIds = {}
                        
                        -- البحث عن ID
                        pcall(function()
                            if item:FindFirstChild("GamePassId") then
                                gamepassId = item.GamePassId.Value
                            elseif item:FindFirstChild("ID") then
                                gamepassId = item.ID.Value
                            end
                        end)
                        
                        -- مسح الـ Assets
                        assetIds = scanForAssetIds(item)
                        
                        local gamepassData = {
                            Name = item.Name,
                            Type = item.ClassName,
                            Object = item,
                            GamePassId = gamepassId,
                            AssetIds = assetIds,
                            TotalAssets = #assetIds,
                            Location = "Shop: " .. obj.Name,
                            FullPath = item:GetFullName()
                        }
                        
                        table.insert(gamepassesInShop, gamepassData)
                    end
                end
                
                if #gamepassesInShop > 0 then
                    for _, gp in pairs(gamepassesInShop) do
                        table.insert(GAMEPASS_DATABASE.SHOP_GAMEPASSES, gp)
                        table.insert(GAMEPASS_DATABASE.ALL_GAMEPASSES, gp)
                        foundCount = foundCount + 1
                        GAMEPASS_DATABASE.TOTAL_IDS = GAMEPASS_DATABASE.TOTAL_IDS + gp.TotalAssets
                        
                        print("✅ Found Shop GamePass: " .. gp.Name .. 
                              " | ID: " .. (gp.GamePassId or "N/A") .. 
                              " | Assets: " .. gp.TotalAssets)
                    end
                end
            end
        end
    end
    
    -- 3. البحث في PlayerGui عن واجهات شراء
    if localPlayer:FindFirstChild("PlayerGui") then
        for _, gui in pairs(localPlayer.PlayerGui:GetDescendants()) do
            local nameLower = gui.Name:lower()
            
            if nameLower:find("shop") or nameLower:find("store") or 
               nameLower:find("buy") or nameLower:find("purchase") then
                
                -- البحث عن أزرار شراء GamePass
                for _, element in pairs(gui:GetDescendants()) do
                    if element:IsA("TextButton") or element:IsA("ImageButton") then
                        local text = ""
                        if element:IsA("TextButton") then
                            text = element.Text:lower()
                        end
                        
                        if text:find("gamepass") or text:find("buy") or 
                           text:find("purchase") or text:find("unlock") then
                            
                            local gamepassId = nil
                            local assetIds = scanForAssetIds(element)
                            
                            -- محاولة استخراج ID من النص
                            if element:IsA("TextButton") then
                                local idMatch = string.match(element.Text, "%d+")
                                if idMatch and #idMatch >= 6 then
                                    gamepassId = tonumber(idMatch)
                                end
                            end
                            
                            local gamepassData = {
                                Name = element.Name,
                                Type = element.ClassName,
                                Object = element,
                                GamePassId = gamepassId,
                                AssetIds = assetIds,
                                TotalAssets = #assetIds,
                                Location = "GUI: " .. gui.Name,
                                FullPath = element:GetFullName()
                            }
                            
                            table.insert(GAMEPASS_DATABASE.STORE_GAMEPASSES, gamepassData)
                            table.insert(GAMEPASS_DATABASE.ALL_GAMEPASSES, gamepassData)
                            foundCount = foundCount + 1
                            GAMEPASS_DATABASE.TOTAL_IDS = GAMEPASS_DATABASE.TOTAL_IDS + #assetIds
                            
                            print("✅ Found GUI GamePass: " .. element.Name .. 
                                  " | ID: " .. (gamepassId or "N/A") .. 
                                  " | Assets: " .. #assetIds)
                        end
                    end
                end
            end
        end
    end
    
    -- 4. البحث عن RemoteEvents للشراء
    if game:FindFirstChild("ReplicatedStorage") then
        for _, remote in pairs(game.ReplicatedStorage:GetDescendants()) do
            if remote:IsA("RemoteEvent") or remote:IsA("RemoteFunction") then
                local nameLower = remote.Name:lower()
                
                if nameLower:find("gamepass") or nameLower:find("buy") or 
                   nameLower:find("purchase") or nameLower:find("unlock") then
                    
                    local gamepassData = {
                        Name = remote.Name,
                        Type = remote.ClassName,
                        Object = remote,
                        GamePassId = nil, -- سيتم اكتشافه عند الاستخدام
                        AssetIds = {},
                        TotalAssets = 0,
                        Location = "Remote: " .. remote:GetFullName(),
                        FullPath = remote:GetFullName(),
                        IsRemote = true
                    }
                    
                    table.insert(GAMEPASS_DATABASE.ALL_GAMEPASSES, gamepassData)
                    foundCount = foundCount + 1
                    
                    print("✅ Found GamePass Remote: " .. remote.Name)
                end
            end
        end
    end
    
    -- 5. محاولة الحصول على معلومات GamePass من MarketplaceService
    task.spawn(function()
        for _, gamepassData in pairs(GAMEPASS_DATABASE.ALL_GAMEPASSES) do
            if gamepassData.GamePassId then
                pcall(function()
                    local info = MarketplaceService:GetProductInfo(gamepassData.GamePassId, Enum.InfoType.GamePass)
                    gamepassData.MarketplaceInfo = info
                    gamepassData.Description = info.Description
                    gamepassData.Price = info.PriceInRobux
                    print("📋 GamePass Info: " .. info.Name .. " | Price: " .. (info.PriceInRobux or 0) .. " Robux")
                end)
            end
        end
    end)
    
    print("\n📊 GAMEPASS SCAN RESULTS:")
    print("=" .. string.rep("=", 50))
    print("🛍️ Shop GamePasses: " .. #GAMEPASS_DATABASE.SHOP_GAMEPASSES)
    print("🏪 Store GamePasses: " .. #GAMEPASS_DATABASE.STORE_GAMEPASSES)
    print("🎮 Direct GamePasses: " .. #GAMEPASS_DATABASE.DIRECT_GAMEPASSES)
    print("📦 Total GamePasses: " .. #GAMEPASS_DATABASE.ALL_GAMEPASSES)
    print("🔢 Total Asset IDs: " .. GAMEPASS_DATABASE.TOTAL_IDS)
    print("=" .. string.rep("=", 50))
    
    return GAMEPASS_DATABASE
end

-- 🎨 واجهة الهاتف
function CREATE_GAMEPASS_SCANNER_UI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "GamePassScannerUI"
    gui.ResetOnSpawn = false
    gui.Parent = localPlayer:WaitForChild("PlayerGui")
    
    -- الإطار الرئيسي
    local mainFrame = Instance.new("Frame")
    mainFrame.Name = "MainFrame"
    mainFrame.Size = UDim2.new(0.95, 0, 0.9, 0)
    mainFrame.Position = UDim2.new(0.025, 0, 0.05, 0)
    mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
    mainFrame.BackgroundTransparency = 0.1
    mainFrame.BorderSizePixel = 0
    mainFrame.Parent = gui
    
    -- العنوان
    local title = Instance.new("TextLabel")
    title.Text = "🎮 GAMEPASS DEEP SCANNER"
    title.Size = UDim2.new(1, 0, 0.07, 0)
    title.Position = UDim2.new(0, 0, 0, 0)
    title.BackgroundColor3 = Color3.fromRGB(100, 0, 150)
    title.TextColor3 = Color3.new(1, 1, 1)
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 16
    title.TextScaled = true
    title.Parent = mainFrame
    
    -- زر المسح
    local scanBtn = Instance.new("TextButton")
    scanBtn.Text = "🔍 SCAN ALL GAMEPASSES"
    scanBtn.Size = UDim2.new(0.48, 0, 0.07, 0)
    scanBtn.Position = UDim2.new(0.01, 0, 0.08, 0)
    scanBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 200)
    scanBtn.TextColor3 = Color3.new(1, 1, 1)
    scanBtn.Font = Enum.Font.GothamBold
    scanBtn.TextSize = 12
    scanBtn.TextScaled = true
    scanBtn.Parent = mainFrame
    
    -- زر الإغلاق
    local closeBtn = Instance.new("TextButton")
    closeBtn.Text = "✕"
    closeBtn.Size = UDim2.new(0.07, 0, 0.07, 0)
    closeBtn.Position = UDim2.new(0.93, 0, 0, 0)
    closeBtn.BackgroundColor3 = Color3.fromRGB(150, 0, 0)
    closeBtn.TextColor3 = Color3.new(1, 1, 1)
    closeBtn.Font = Enum.Font.GothamBlack
    closeBtn.TextSize = 16
    closeBtn.Parent = mainFrame
    
    -- تبويبات
    local tabFrame = Instance.new("Frame")
    tabFrame.Size = UDim2.new(1, 0, 0.08, 0)
    tabFrame.Position = UDim2.new(0, 0, 0.16, 0)
    tabFrame.BackgroundTransparency = 1
    tabFrame.Parent = mainFrame
    
    local tabs = {
        {"🛍️ SHOPS", "SHOP_GAMEPASSES", Color3.fromRGB(255, 100, 100)},
        {"🏪 STORES", "STORE_GAMEPASSES", Color3.fromRGB(100, 150, 255)},
        {"🎮 DIRECT", "DIRECT_GAMEPASSES", Color3.fromRGB(100, 255, 100)},
        {"📊 ALL", "ALL_GAMEPASSES", Color3.fromRGB(255, 215, 0)}
    }
    
    local tabButtons = {}
    
    for i, tabInfo in ipairs(tabs) do
        local tabBtn = Instance.new("TextButton")
        tabBtn.Name = "Tab_" .. tabInfo[2]
        tabBtn.Text = tabInfo[1]
        tabBtn.Size = UDim2.new(0.23, 0, 0.9, 0)
        tabBtn.Position = UDim2.new(0.01 + ((i-1) * 0.24), 0, 0.05, 0)
        tabBtn.BackgroundColor3 = tabInfo[3]
        tabBtn.TextColor3 = Color3.new(1, 1, 1)
        tabBtn.Font = Enum.Font.GothamBold
        tabBtn.TextSize = 10
        tabBtn.TextScaled = true
        tabBtn.Parent = tabFrame
        tabButtons[tabInfo[2]] = tabBtn
    end
    
    -- منطقة المحتوى
    local contentFrame = Instance.new("ScrollingFrame")
    contentFrame.Name = "ContentFrame"
    contentFrame.Size = UDim2.new(0.98, 0, 0.7, 0)
    contentFrame.Position = UDim2.new(0.01, 0, 0.25, 0)
    contentFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    contentFrame.BackgroundTransparency = 0.1
    contentFrame.BorderSizePixel = 0
    contentFrame.ScrollBarThickness = 8
    contentFrame.ScrollBarImageColor3 = Color3.fromRGB(100, 100, 150)
    contentFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    contentFrame.Parent = mainFrame
    
    -- الإحصائيات
    local statsLabel = Instance.new("TextLabel")
    statsLabel.Name = "StatsLabel"
    statsLabel.Text = "Ready to scan... Total: 0"
    statsLabel.Size = UDim2.new(1, 0, 0.04, 0)
    statsLabel.Position = UDim2.new(0, 0, 0.96, 0)
    statsLabel.BackgroundTransparency = 1
    statsLabel.TextColor3 = Color3.new(0, 1, 1)
    statsLabel.Font = Enum.Font.GothamBold
    statsLabel.TextSize = 11
    statsLabel.TextXAlignment = Enum.TextXAlignment.Center
    statsLabel.Parent = mainFrame
    
    -- متغيرات
    local currentTab = "ALL_GAMEPASSES"
    
    -- عرض المحتوى
    function DISPLAY_GAMEPASSES(tabKey)
        currentTab = tabKey
        contentFrame:ClearAllChildren()
        
        local displayData = GAMEPASS_DATABASE[tabKey] or {}
        
        if #displayData == 0 then
            local noData = Instance.new("TextLabel")
            noData.Text = "No GamePasses found in this category.\nPress SCAN button first."
            noData.Size = UDim2.new(0.9, 0, 0.2, 0)
            noData.Position = UDim2.new(0.05, 0, 0.4, 0)
            noData.BackgroundTransparency = 1
            noData.TextColor3 = Color3.new(1, 1, 0)
            noData.Font = Enum.Font.GothamBold
            noData.TextSize = 14
            noData.TextWrapped = true
            noData.TextXAlignment = Enum.TextXAlignment.Center
            noData.Parent = contentFrame
            return
        end
        
        local yOffset = 5
        
        for i, gamepass in ipairs(displayData) do
            -- إطار لكل GamePass
            local gpFrame = Instance.new("Frame")
            gpFrame.Name = "GP_" .. i
            gpFrame.Size = UDim2.new(0.96, 0, 0, 70)
            gpFrame.Position = UDim2.new(0.02, 0, 0, yOffset)
            gpFrame.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
            gpFrame.BackgroundTransparency = 0.2
            gpFrame.BorderSizePixel = 0
            gpFrame.Parent = contentFrame
            
            -- اسم GamePass
            local nameLabel = Instance.new("TextLabel")
            nameLabel.Text = "🎫 " .. gamepass.Name
            nameLabel.Size = UDim2.new(0.7, 0, 0.3, 0)
            nameLabel.Position = UDim2.new(0.02, 0, 0.1, 0)
            nameLabel.BackgroundTransparency = 1
            nameLabel.TextColor3 = Color3.new(1, 1, 1)
            nameLabel.Font = Enum.Font.GothamBold
            nameLabel.TextSize = 12
            nameLabel.TextXAlignment = Enum.TextXAlignment.Left
            nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
            nameLabel.Parent = gpFrame
            
            -- المعلومات
            local infoLabel = Instance.new("TextLabel")
            local infoText = string.format("ID: %s | Assets: %d", 
                gamepass.GamePassId or "N/A", 
                gamepass.TotalAssets)
            
            if gamepass.Price then
                infoText = infoText .. " | Price: " .. gamepass.Price .. " Robux"
            end
            
            infoLabel.Text = infoText
            infoLabel.Size = UDim2.new(0.7, 0, 0.25, 0)
            infoLabel.Position = UDim2.new(0.02, 0, 0.4, 0)
            infoLabel.BackgroundTransparency = 1
            infoLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
            infoLabel.Font = Enum.Font.Gotham
            infoLabel.TextSize = 10
            infoLabel.TextXAlignment = Enum.TextXAlignment.Left
            infoLabel.Parent = gpFrame
            
            -- الموقع
            local locationLabel = Instance.new("TextLabel")
            locationLabel.Text = "📍 " .. gamepass.Location
            locationLabel.Size = UDim2.new(0.7, 0, 0.25, 0)
            locationLabel.Position = UDim2.new(0.02, 0, 0.65, 0)
            locationLabel.BackgroundTransparency = 1
            locationLabel.TextColor3 = Color3.fromRGB(150, 150, 255)
            locationLabel.Font = Enum.Font.Gotham
            locationLabel.TextSize = 9
            locationLabel.TextXAlignment = Enum.TextXAlignment.Left
            locationLabel.TextTruncate = Enum.TextTruncate.AtEnd
            locationLabel.Parent = gpFrame
            
            -- زر النسخ (كل البيانات)
            local copyAllBtn = Instance.new("TextButton")
            copyAllBtn.Name = "CopyAll_" .. i
            copyAllBtn.Text = "📋 ALL"
            copyAllBtn.Size = UDim2.new(0.2, 0, 0.5, 0)
            copyAllBtn.Position = UDim2.new(0.72, 0, 0.25, 0)
            copyAllBtn.BackgroundColor3 = Color3.fromRGB(100, 100, 200)
            copyAllBtn.TextColor3 = Color3.new(1, 1, 1)
            copyAllBtn.Font = Enum.Font.GothamBold
            copyAllBtn.TextSize = 10
            copyAllBtn.TextScaled = true
            copyAllBtn.Parent = gpFrame
            
            -- زر نسخ الـ IDs فقط
            local copyIdsBtn = Instance.new("TextButton")
            copyIdsBtn.Text = "#️⃣ IDs"
            copyIdsBtn.Size = UDim2.new(0.1, 0, 0.5, 0)
            copyIdsBtn.Position = UDim2.new(0.86, 0, 0.25, 0)
            copyIdsBtn.BackgroundColor3 = Color3.fromRGB(200, 150, 0)
            copyIdsBtn.TextColor3 = Color3.new(1, 1, 1)
            copyIdsBtn.Font = Enum.Font.GothamBold
            copyIdsBtn.TextSize = 10
            copyIdsBtn.TextScaled = true
            copyIdsBtn.Parent = gpFrame
            
            -- أحداث النسخ
            copyAllBtn.MouseButton1Click:Connect(function()
                -- بناء نص كل البيانات
                local allText = "🎫 GAMEPASS INFORMATION\n"
                allText = allText .. string.rep("=", 40) .. "\n\n"
                allText = allText .. "Name: " .. gamepass.Name .. "\n"
                allText = allText .. "Type: " .. gamepass.Type .. "\n"
                allText = allText .. "Location: " .. gamepass.Location .. "\n"
                allText = allText .. "Path: " .. gamepass.FullPath .. "\n\n"
                
                if gamepass.GamePassId then
                    allText = allText .. "🎯 GAMEPASS ID: " .. gamepass.GamePassId .. "\n"
                end
                
                if gamepass.Description then
                    allText = allText .. "📝 Description: " .. gamepass.Description .. "\n"
                end
                
                if gamepass.Price then
                    allText = allText .. "💰 Price: " .. gamepass.Price .. " Robux\n"
                end
                
                allText = allText .. "\n🔗 RBXASSET IDs (" .. gamepass.TotalAssets .. "):\n"
                allText = allText .. string.rep("-", 30) .. "\n"
                
                for j, asset in ipairs(gamepass.AssetIds) do
                    allText = allText .. j .. ". [" .. asset.Type .. "] " .. asset.Name .. "\n"
                    allText = allText .. "   " .. asset.Id .. "\n\n"
                end
                
                -- عرض للنصوص الطويلة
                local copyGui = Instance.new("ScreenGui")
                copyGui.Parent = localPlayer.PlayerGui
                
                local copyFrame = Instance.new("Frame")
                copyFrame.Size = UDim2.new(0.9, 0, 0.8, 0)
                copyFrame.Position = UDim2.new(0.05, 0, 0.1, 0)
                copyFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 40)
                copyFrame.Parent = copyGui
                
                local copyBox = Instance.new("TextBox")
                copyBox.Text = allText
                copyBox.Size = UDim2.new(0.9, 0, 0.85, 0)
                copyBox.Position = UDim2.new(0.05, 0, 0.05, 0)
                copyBox.MultiLine = true
                copyBox.TextWrapped = false
                copyBox.ClearTextOnFocus = false
                copyBox.BackgroundTransparency = 1
                copyBox.TextColor3 = Color3.new(0, 1, 0)
                copyBox.Font = Enum.Font.Code
                copyBox.TextSize = 11
                copyBox.TextXAlignment = Enum.TextXAlignment.Left
                copyBox.TextYAlignment = Enum.TextYAlignment.Top
                copyBox.Parent = copyFrame
                
                -- تحديد النص للنسخ
                copyBox:CaptureFocus()
                copyBox.SelectionStart = 1
                copyBox.CursorPosition = #allText
                
                local closeCopy = Instance.new("TextButton")
                closeCopy.Text = "✓ TEXT SELECTED - COPY NOW"
                closeCopy.Size = UDim2.new(0.9, 0, 0.08, 0)
                closeCopy.Position = UDim2.new(0.05, 0, 0.92, 0)
                closeCopy.BackgroundColor3 = Color3.fromRGB(0, 200, 0)
                closeCopy.TextColor3 = Color3.new(1, 1, 1)
                closeCopy.Font = Enum.Font.GothamBold
                closeCopy.Parent = copyFrame
                
                closeCopy.MouseButton1Click:Connect(function()
                    copyGui:Destroy()
                end)
            end)
            
            copyIdsBtn.MouseButton1Click:Connect(function()
                -- بناء نص الـ IDs فقط
                local idsText = "🎯 GAMEPASS IDs for: " .. gamepass.Name .. "\n"
                idsText = idsText .. string.rep("=", 40) .. "\n\n"
                
                -- GamePass ID
                if gamepass.GamePassId then
                    idsText = idsText .. "🎫 GamePass ID: " .. gamepass.GamePassId .. "\n\n"
                end
                
                -- كل الـ rbxassetid
                if #gamepass.AssetIds > 0 then
                    idsText = idsText .. "🔗 RBXASSET IDs (" .. #gamepass.AssetIds .. "):\n"
                    for j, asset in ipairs(gamepass.AssetIds) do
                        idsText = idsText .. asset.Id .. "\n"
                    end
                else
                    idsText = idsText .. "No rbxasset IDs found inside this GamePass.\n"
                end
                
                -- عرض للنسخ
                local idsGui = Instance.new("ScreenGui")
                idsGui.Parent = localPlayer.PlayerGui
                
                local idsFrame = Instance.new("Frame")
                idsFrame.Size = UDim2.new(0.8, 0, 0.6, 0)
                idsFrame.Position = UDim2.new(0.1, 0, 0.2, 0)
                idsFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 40)
                idsFrame.Parent = idsGui
                
                local idsBox = Instance.new("TextBox")
                idsBox.Text = idsText
                idsBox.Size = UDim2.new(0.9, 0, 0.8, 0)
                idsBox.Position = UDim2.new(0.05, 0, 0.05, 0)
                idsBox.MultiLine = true
                idsBox.TextWrapped = false
                idsBox.ClearTextOnFocus = false
                idsBox.BackgroundTransparency = 1
                idsBox.TextColor3 = Color3.new(1, 1, 0)
                idsBox.Font = Enum.Font.Code
                idsBox.TextSize = 11
                idsBox.TextXAlignment = Enum.TextXAlignment.Left
                idsBox.TextYAlignment = Enum.TextYAlignment.Top
                idsBox.Parent = idsFrame
                
                -- تحديد النص للنسخ
                idsBox:CaptureFocus()
                idsBox.SelectionStart = 1
                idsBox.CursorPosition = #idsText
                
                local closeIds = Instance.new("TextButton")
                closeIds.Text = "✓ TEXT SELECTED - COPY NOW"
                closeIds.Size = UDim2.new(0.9, 0, 0.1, 0)
                closeIds.Position = UDim2.new(0.05, 0, 0.88, 0)
                closeIds.BackgroundColor3 = Color3.fromRGB(0, 200, 0)
                closeIds.TextColor3 = Color3.new(1, 1, 1)
                closeIds.Font = Enum.Font.GothamBold
                closeIds.Parent = idsFrame
                
                closeIds.MouseButton1Click:Connect(function()
                    idsGui:Destroy()
                end)
            end)
            
            yOffset = yOffset + 75
        end
        
        -- تحديث الإحصائيات
        statsLabel.Text = string.format(
            "📊 Showing: %d GamePasses | Total Assets: %d",
            #displayData,
            GAMEPASS_DATABASE.TOTAL_IDS
        )
    end
    
    -- أحداث التبويبات
    for tabKey, tabBtn in pairs(tabButtons) do
        tabBtn.MouseButton1Click:Connect(function()
            -- إعادة تلوين كل الأزرار
            for key, btn in pairs(tabButtons) do
                local originalColor = nil
                if key == "SHOP_GAMEPASSES" then originalColor = Color3.fromRGB(255, 100, 100)
                elseif key == "STORE_GAMEPASSES" then originalColor = Color3.fromRGB(100, 150, 255)
                elseif key == "DIRECT_GAMEPASSES" then originalColor = Color3.fromRGB(100, 255, 100)
                elseif key == "ALL_GAMEPASSES" then originalColor = Color3.fromRGB(255, 215, 0) end
                
                btn.BackgroundColor3 = originalColor
            end
            
            -- تلوين الزر النشط
            tabBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            tabBtn.TextColor3 = Color3.fromRGB(0, 0, 0)
            
            DISPLAY_GAMEPASSES(tabKey)
        end)
    end
    
    -- حدث المسح
    scanBtn.MouseButton1Click:Connect(function()
        scanBtn.Text = "⏳ SCANNING GAMEPASSES..."
        scanBtn.BackgroundColor3 = Color3.fromRGB(255, 150, 0)
        statsLabel.Text = "⏳ Scanning for GamePasses in Shops, Stores, and Game..."
        
        task.spawn(function()
            SCAN_ALL_GAMEPASSES()
            DISPLAY_GAMEPASSES(currentTab)
            
            scanBtn.Text = "🔍 RESCAN"
            scanBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 200)
            
            -- تفعيل تبويب ALL
            tabButtons["ALL_GAMEPASSES"].BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            tabButtons["ALL_GAMEPASSES"].TextColor3 = Color3.fromRGB(0, 0, 0)
        end)
    end)
    
    -- حدث الإغلاق
    closeBtn.MouseButton1Click:Connect(function()
        gui:Destroy()
    end)
    
    -- المسح التلقائي الأولي
    task.spawn(function()
        wait(2)
        scanBtn.Text = "⏳ AUTO-SCANNING..."
        SCAN_ALL_GAMEPASSES()
        DISPLAY_GAMEPASSES("ALL_GAMEPASSES")
        scanBtn.Text = "🔍 RESCAN"
        scanBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 200)
    end)
    
    return gui
end

-- ============================================
-- 🚀 التشغيل الفوري
-- ============================================

CREATE_GAMEPASS_SCANNER_UI()

print("\n" .. string.rep("🎮", 70))
print("🎮 GAMEPASS DEEP SCANNER LOADED!")
print("📱 Mobile Interface Ready")
print("✨ Features:")
print("   • Scans ALL GamePasses in Shops, Stores, and Game")
print("   • Finds GamePass IDs and ALL rbxassetid inside each")
print("   • Two copy buttons: ALL data or IDs only")
print("   • Categorized display (Shops, Stores, Direct, All)")
print("   • Shows price and description from Marketplace")
print("   • Real-time statistics")
print(string.rep("🎮", 70))

print("\n🎯 What this script finds:")
print("   1. GamePass IDs in Shops and Stores")
print("   2. ALL rbxassetid inside each GamePass")
print("   3. GamePass prices and descriptions")
print("   4. GamePass locations in the game")
print("   5. RemoteEvents for purchasing GamePasses")

print("\n📝 Usage:")
print("   1. Press SCAN button to find all GamePasses")
print("   2. Select tab (Shops, Stores, Direct, All)")
print("   3. Press 📋 ALL to copy all information")
print("   4. Press #️⃣ IDs to copy only GamePass ID and rbxassetid")
print("   5. All text will be selected for phone copy")
