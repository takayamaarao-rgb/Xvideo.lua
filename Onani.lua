-- サービス取得
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- ===== 設定 =====
local TOY_FOLDER_SUFFIX = "SpawnedInToys"
local TARGET_NAME = "NinjaKunai"

-- ===== 状態 =====
local enabled = false
local currentOwner = nil  -- 現在のNinja所有者

-- ===== 自分のNinjaKunaiを見つける =====
local function findMyNinja(player)
    local playerName = player.Name
    
    for _, obj in ipairs(workspace:GetChildren()) do
        -- 自分の"SpawnedInToys"フォルダを探す
        if obj.Name == playerName .. TOY_FOLDER_SUFFIX then
            local toyNumber = obj:FindFirstChild("ToyNumber")
            if toyNumber then
                -- 再帰的にNinjaKunaiを探す
                local function searchRecursive(parent)
                    for _, child in ipairs(parent:GetChildren()) do
                        if child.Name == TARGET_NAME then
                            return child
                        end
                        local found = searchRecursive(child)
                        if found then return found end
                    end
                    return nil
                end
                return searchRecursive(toyNumber)
            end
        end
    end
    return nil
end

-- ===== ターゲットプレイヤーの前にTP =====
local function teleportToPlayer(ninja, targetPlayer)
    if not ninja or not targetPlayer then return end
    
    local ninjaHumanoid = ninja:FindFirstChildWhichIsA("Humanoid")
    local ninjaRoot = ninja:FindFirstChild("HumanoidRootPart") or ninja:FindFirstChild("Torso")
    local targetChar = targetPlayer.Character
    local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
    
    if ninjaHumanoid and ninjaRoot and targetRoot and ninjaHumanoid.Health > 0 then
        -- ターゲットの目の前（1.5メートル前）にTP
        local targetCFrame = targetRoot.CFrame
        local frontOffset = targetCFrame.LookVector * 2.5
        local tpPosition = targetCFrame.Position + frontOffset + Vector3.new(0, 2, 0)
        
        ninjaRoot.CFrame = CFrame.new(tpPosition, targetRoot.Position)
        
        -- パンチアニメーション風（Humanoidのジャンプで表現）
        ninjaHumanoid.Jump = true
        task.wait(0.05)
        ninjaHumanoid.Jump = false
        
        return true
    end
    return false
end

-- ===== メインループ =====
local function mainLoop()
    while enabled do
        -- 現在のプレイヤー一覧
        local players = Players:GetPlayers()
        
        for _, owner in ipairs(players) do
            -- 自分のNinjaを探す
            local myNinja = findMyNinja(owner)
            
            if myNinja then
                -- 他のプレイヤーを探す
                for _, target in ipairs(players) do
                    if target ~= owner then  -- 自分以外のプレイヤー
                        local targetChar = target.Character
                        if targetChar and targetChar:FindFirstChild("HumanoidRootPart") then
                            -- 目の前にTPしてパンパン
                            local success = teleportToPlayer(myNinja, target)
                            
                            if success then
                                -- エフェクト（光の効果を追加）
                                local attachment = Instance.new("Attachment")
                                local particle = Instance.new("ParticleEmitter")
                                local targetPos = targetChar.HumanoidRootPart.Position
                                
                                attachment.Parent = myNinja:FindFirstChild("HumanoidRootPart") or myNinja
                                particle.Parent = attachment
                                particle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
                                particle.Rate = 100
                                particle.Lifetime = NumberRange.new(0.2)
                                particle.SpreadAngle = Vector2.new(360, 360)
                                particle.VelocityInheritance = 0
                                
                                task.wait(0.1)
                                particle:Destroy()
                                attachment:Destroy()
                                
                                -- ちょっと待ってから次のターゲット
                                task.wait(0.15)
                            end
                        end
                    end
                end
            end
        end
        
        task.wait(0.2)  -- 0.2秒ごとに全プレイヤーのNinjaをチェック
    end
end

-- ===== UI作成 =====
local function createUI(player)
    local playerGui = player:WaitForChild("PlayerGui")
    
    -- 古いUI削除
    local oldGui = playerGui:FindFirstChild("NinjaPunchUI")
    if oldGui then oldGui:Destroy() end
    
    -- 新しいUI
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "NinjaPunchUI"
    screenGui.Parent = playerGui
    
    -- メインボタン
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0, 200, 0, 60)
    button.Position = UDim2.new(0.5, -100, 0, 50)
    button.Text = "⚡ NINJA MODE: OFF"
    button.BackgroundColor3 = Color3.fromRGB(150, 40, 40)
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 18
    button.Parent = screenGui
    
    -- 見た目改善
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 15)
    corner.Parent = button
    
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 2
    stroke.Color = Color3.new(1, 1, 1)
    stroke.Parent = button
    
    -- 状態表示
    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(0, 200, 0, 30)
    status.Position = UDim2.new(0.5, -100, 0, 115)
    status.Text = "🔴 停止中"
    status.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    status.TextColor3 = Color3.new(1, 1, 1)
    status.Font = Enum.Font.Gotham
    status.TextSize = 14
    status.Parent = screenGui
    
    local statusCorner = Instance.new("UICorner")
    statusCorner.CornerRadius = UDim.new(0, 10)
    statusCorner.Parent = status
    
    -- カウンター表示（何回TPしたか）
    local counter = Instance.new("TextLabel")
    counter.Size = UDim2.new(0, 200, 0, 25)
    counter.Position = UDim2.new(0.5, -100, 0, 150)
    counter.Text = "TP回数: 0"
    counter.BackgroundTransparency = 1
    counter.TextColor3 = Color3.new(1, 1, 0.5)
    counter.Font = Enum.Font.Gotham
    counter.TextSize = 12
    counter.Parent = screenGui
    
    local tpCount = 0
    local lastNinja = nil
    
    -- ボタンクリック
    button.MouseButton1Click:Connect(function()
        enabled = not enabled
        
        if enabled then
            button.Text = "⚡ NINJA MODE: ON"
            button.BackgroundColor3 = Color3.fromRGB(50, 150, 50)
            status.Text = "🟢 アクティブ - 他のプレイヤーを襲撃中"
            status.BackgroundColor3 = Color3.fromRGB(30, 80, 30)
            
            -- 自分のNinjaを確認
            local myNinja = findMyNinja(player)
            if not myNinja then
                status.Text = "⚠️ NinjaKunaiが見つかりません！"
                status.BackgroundColor3 = Color3.fromRGB(150, 50, 0)
            else
                lastNinja = myNinja
                -- メインループを開始（新しいスレッドで）
                task.spawn(function()
                    while enabled do
                        local currentNinja = findMyNinja(player)
                        if not currentNinja then
                            status.Text = "⚠️ Ninja消失！再探索中..."
                            status.BackgroundColor3 = Color3.fromRGB(150, 50, 0)
                            task.wait(1)
                        else
                            status.Text = "🟢 アクティブ - TP中..."
                            status.BackgroundColor3 = Color3.fromRGB(30, 80, 30)
                            
                            -- 他のプレイヤーを探す
                            local targets = {}
                            for _, p in ipairs(Players:GetPlayers()) do
                                if p ~= player and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                                    table.insert(targets, p)
                                end
                            end
                            
                            if #targets > 0 then
                                for _, target in ipairs(targets) do
                                    if teleportToPlayer(currentNinja, target) then
                                        tpCount = tpCount + 1
                                        counter.Text = "TP回数: " .. tpCount
                                        
                                        -- パンチ音（オプション）
                                        -- game:GetService("SoundService"):PlayLocalSound()
                                    end
                                    task.wait(0.1)  -- 高速連続TP
                                end
                            end
                            
                            task.wait(0.3)
                        end
                    end
                end)
            end
        else
            button.Text = "⚡ NINJA MODE: OFF"
            button.BackgroundColor3 = Color3.fromRGB(150, 40, 40)
            status.Text = "🔴 停止中"
            status.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        end
    end)
end

-- ===== プレイヤー参加時 =====
Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        task.wait(0.5)
        createUI(player)
    end)
    
    if player.Character then
        task.wait(0.5)
        createUI(player)
    else
        player.CharacterAdded:Wait()
        task.wait(0.5)
        createUI(player)
    end
end)

-- 既存プレイヤー
for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(function()
        if player.Character then
            createUI(player)
        else
            player.CharacterAdded:Wait()
            createUI(player)
        end
    end)
end

print("✅ NinjaKunai TPパンチシステム起動！")
print("📌 使い方: 画面中央のボタンを押すと、自分のNinjaKunaiが他のプレイヤーの目の前にTPしてパンチします")
