-- サービス取得
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- ===== 設定 =====
local TOY_FOLDER_SUFFIX = "SpawnedInToys"      -- フォルダ名の末尾（例: UehdhdhhhaahxbSpawnedInToys）
local TARGET_NAME = "NinjaKunai"               -- 探すオブジェクト名
local UPDATE_INTERVAL = 0.1                   -- テレポート間隔（秒）
local TP_OFFSET = Vector3.new(0, 3, 0)         -- テレポート時の高さオフセット

-- ===== 状態 =====
local enabled = false
local teleportLoopConnection = nil

-- ===== 再帰的にNinjaKunaiを探す =====
local function findNinjaKunaiRecursive(parent)
    -- 直接の子をチェック
    for _, child in ipairs(parent:GetChildren()) do
        if child.Name == TARGET_NAME then
            return child
        end
    end
    -- 再帰的に子の子をチェック
    for _, child in ipairs(parent:GetChildren()) do
        local found = findNinjaKunaiRecursive(child)
        if found then return found end
    end
    return nil
end

-- ===== すべてのNinjaKunaiとその所有者を取得 =====
local function getAllNinjaKunais()
    local results = {}
    
    for _, obj in ipairs(workspace:GetChildren()) do
        -- "～SpawnedInToys" という名前のオブジェクトを探す
        if obj:IsA("Folder") or obj:IsA("Model") then
            if obj.Name:match(TOY_FOLDER_SUFFIX .. "$") then
                -- 所有者名を抽出（SpawnedInToysの前の部分）
                local ownerName = obj.Name:gsub(TOY_FOLDER_SUFFIX .. "$", "")
                
                -- ToyNumberフォルダを探す
                local toyNumber = obj:FindFirstChild("ToyNumber")
                if toyNumber then
                    local ninja = findNinjaKunaiRecursive(toyNumber)
                    if ninja then
                        table.insert(results, {
                            ninja = ninja,
                            ownerName = ownerName
                        })
                    end
                end
            end
        end
    end
    
    return results
end

-- ===== テレポート処理（高速ループ） =====
local function startTeleportLoop()
    if teleportLoopConnection then
        teleportLoopConnection:Disconnect()
        teleportLoopConnection = nil
    end
    
    teleportLoopConnection = game:GetService("RunService").Heartbeat:Connect(function(deltaTime)
        if not enabled then return end
        
        local allNinjas = getAllNinjaKunais()
        if #allNinjas == 0 then return end
        
        local players = Players:GetPlayers()
        
        -- 各Ninjaに対して処理
        for _, data in ipairs(allNinjas) do
            local ninja = data.ninja
            local ownerName = data.ownerName
            
            -- NinjaがModelでHumanoidRootPartを持っているか確認
            local humanoid = ninja:FindFirstChildWhichIsA("Humanoid")
            local rootPart = ninja:FindFirstChild("HumanoidRootPart") or ninja:FindFirstChild("Torso") or ninja:FindFirstChild("UpperTorso")
            
            if humanoid and rootPart and humanoid.Health > 0 then
                -- 所有者以外のプレイヤーをリストアップ
                local targetPlayers = {}
                for _, player in ipairs(players) do
                    if player.Name ~= ownerName then
                        local character = player.Character
                        if character and character:FindFirstChild("HumanoidRootPart") then
                            table.insert(targetPlayers, player)
                        end
                    end
                end
                
                -- ターゲットがいる場合、全員の位置に順次テレポート
                for _, targetPlayer in ipairs(targetPlayers) do
                    local targetChar = targetPlayer.Character
                    if targetChar then
                        local targetRoot = targetChar:FindFirstChild("HumanoidRootPart")
                        if targetRoot then
                            -- 高速テレポート実行
                            rootPart.CFrame = targetRoot.CFrame + TP_OFFSET
                        end
                    end
                end
            end
        end
    end)
end

-- ===== UI作成 =====
local function createUIForPlayer(player)
    local playerGui = player:WaitForChild("PlayerGui")
    
    -- 既存のUIがあれば削除
    local existingGui = playerGui:FindFirstChild("NinjaTrackerUI")
    if existingGui then existingGui:Destroy() end
    
    -- ScreenGui作成
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "NinjaTrackerUI"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = playerGui
    
    -- メインボタン
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0, 180, 0, 50)
    button.Position = UDim2.new(0, 10, 0, 10)
    button.Text = "🔍 Ninja追跡: OFF"
    button.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 18
    button.Parent = screenGui
    
    -- 角丸の効果（UIStrokeで装飾）
    local uiStroke = Instance.new("UIStroke")
    uiStroke.Thickness = 2
    uiStroke.Color = Color3.new(1, 1, 1)
    uiStroke.Parent = button
    
    local uiCorner = Instance.new("UICorner")
    uiCorner.CornerRadius = UDim.new(0, 10)
    uiCorner.Parent = button
    
    -- 状態表示用ラベル（簡易）
    local statusLabel = Instance.new("TextLabel")
    statusLabel.Size = UDim2.new(0, 180, 0, 30)
    statusLabel.Position = UDim2.new(0, 10, 0, 65)
    statusLabel.Text = "停止中"
    statusLabel.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    statusLabel.TextColor3 = Color3.new(1, 1, 1)
    statusLabel.Font = Enum.Font.Gotham
    statusLabel.TextSize = 14
    statusLabel.Parent = screenGui
    
    uiCorner = Instance.new("UICorner")
    uiCorner.CornerRadius = UDim.new(0, 8)
    uiCorner.Parent = statusLabel
    
    -- ボタンクリック処理（RemoteEventを使わず直接サーバー状態変更）
    button.MouseButton1Click:Connect(function()
        enabled = not enabled
        
        if enabled then
            button.Text = "🔍 Ninja追跡: ON"
            button.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
            statusLabel.Text = "🟢 追跡中（所有者以外に転送中）"
            statusLabel.BackgroundColor3 = Color3.fromRGB(30, 80, 30)
            startTeleportLoop()
        else
            button.Text = "🔍 Ninja追跡: OFF"
            button.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
            statusLabel.Text = "🔴 停止中"
            statusLabel.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        end
    end)
    
    -- 初期状態を反映
    if enabled then
        button.Text = "🔍 Ninja追跡: ON"
        button.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
        statusLabel.Text = "🟢 追跡中（所有者以外に転送中）"
        statusLabel.BackgroundColor3 = Color3.fromRGB(30, 80, 30)
    end
end

-- ===== プレイヤー参加時の処理 =====
local function onPlayerAdded(player)
    -- キャラクターが読み込まれるまで少し待つ
    player.CharacterAdded:Connect(function(character)
        task.wait(1)
        createUIForPlayer(player)
    end)
    
    -- すでにキャラクターが存在する場合
    if player.Character then
        task.wait(1)
        createUIForPlayer(player)
    else
        createUIForPlayer(player)
    end
end

-- ===== 既存プレイヤーに適用 =====
for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(function()
        onPlayerAdded(player)
    end)
end

-- ===== 新規プレイヤー監視 =====
Players.PlayerAdded:Connect(onPlayerAdded)

-- ===== サーバー起動時にループを開始（enabled=falseなので動作しない） =====
print("Ninja Tracker システム起動完了（初期状態: OFF）")
print("対象フォルダ: *" .. TOY_FOLDER_SUFFIX .. " → ToyNumber → " .. TARGET_NAME)
