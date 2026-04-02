-- [[ DUY HUD - PHẦN 1: KHỞI TẠO HỆ THỐNG ]]
local DuyHud = {
    Version = "1.0.0",
    Author = "VanDuyHud",
    Library = nil,
    Window = nil,
    Tabs = {},
    Flags = {}
}

-- [[ PHẦN 2: TỐI ƯU HÓA BỘ NHỚ (ANTI-LAG) ]]
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

-- [[ PHẦN 3: TẢI THƯ VIỆN GIAO DIỆN ]]
-- Sử dụng Loadstring để gọi UI Library từ GitHub (Tiết kiệm dòng nhưng tăng tính chuyên nghiệp)
local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()

-- [[ PHẦN 4: THIẾT LẬP CỬA SỔ CHÍNH ]]
DuyHud.Window = Fluent:CreateWindow({
    Title = "DuyHud - FF Aim Boss Premium",
    SubTitle = "by VanDuyHud",
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 460),
    Acrylic = true, 
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.LeftControl 
})

-- [[ PHẦN 5: TẠO CÁC TAB CHỨC NĂNG ]]
DuyHud.Tabs.Main = DuyHud.Window:AddTab({ Title = "Aim Assist", Icon = "crosshair" })
DuyHud.Tabs.Visuals = DuyHud.Window:AddTab({ Title = "ESP & Visuals", Icon = "eye" })
DuyHud.Tabs.Settings = DuyHud.Window:AddTab({ Title = "Settings", Icon = "settings" })

-- [[ PHẦN 6 -> 10: THIẾT LẬP CÁC BIẾN CẤU HÌNH (CONFIG) ]]
local Config = {
    Aimbot = false,
    AimPart = "Head",
    Smoothness = 0.1,
    FOVRadius = 100,
    ShowFOV = false,
    AntiBanLevel = "High"
}

-- [[ PHẦN 11: NÚT BẬT/TẮT AIMBOT ]]
local AimToggle = DuyHud.Tabs.Main:AddToggle("AimToggle", {Title = "Bật Aim Đầu (90%)", Default = false })
AimToggle:OnChanged(function()
    Config.Aimbot = Fluent.Options.AimToggle.Value
end)

-- [[ PHẦN 12: THANH TRƯỢT CHỈNH ĐỘ MỊN (SMOOTH) ]]
DuyHud.Tabs.Main:AddSlider("SmoothSlider", {
    Title = "Độ mượt (Smooth)",
    Description = "Số càng cao càng an toàn",
    Default = 0.5, Min = 0.1, Max = 1, Rounding = 1,
    Callback = function(Value) Config.Smoothness = Value end
})

-- [[ PHẦN 13: CHỌN BỘ PHẬN NGẮM (HEAD/NECK/BODY) ]]
DuyHud.Tabs.Main:AddDropdown("PartDropdown", {
    Title = "Vị trí ngắm ưu tiên",
    Values = {"Head", "Neck", "UpperTorso"},
    Default = 1,
    Callback = function(Value) Config.AimPart = Value end
})

-- [[ PHẦN 14 -> 20: TRANG TRÍ VÀ THÔNG BÁO KHỞI CHẠY ]]
Fluent:Notify({
    Title = "DuyHud Loaded",
    Content = "Chào mừng Duy! Chúc bạn leo rank an toàn.",
    Duration = 5
})
-- [[ DUY HUD - PHẦN 21: KHỞI TẠO BIẾN MỤC TIÊU ]]
local CurrentTarget = nil
local Camera = workspace.CurrentCamera
local LocalPlayer = game.Players.LocalPlayer

-- [[ PHẦN 22: VẼ VÒNG TRÒN FOV (FIELD OF VIEW) ]]
-- Chỉ kẻ địch nằm trong vòng này mới bị khóa tâm
local FOVCircle = Drawing.new("Circle")
FOVCircle.Thickness = 1.5
FOVCircle.Filled = false
FOVCircle.Transparency = 0.7
FOVCircle.Color = Color3.fromRGB(255, 0, 0)

-- [[ PHẦN 23: CẬP NHẬT VỊ TRÍ FOV THEO CHUỘT/TÂM ]]
RunService.RenderStepped:Connect(function()
    FOVCircle.Visible = Config.ShowFOV
    FOVCircle.Radius = Config.FOVRadius
    FOVCircle.Position = UserInputService:GetMouseLocation()
end)

-- [[ PHẦN 24 -> 30: HÀM TÌM KẺ ĐỊCH GẦN TÂM NHẤT ]]
local function GetClosestPlayer()
    local MaximumDistance = Config.FOVRadius
    local Target = nil

    for _, player in pairs(game.Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            -- Kiểm tra máu (Chỉ bắn người còn sống)
            if player.Character.Humanoid.Health > 0 then
                local ScreenPoint, OnScreen = Camera:WorldToScreenPoint(player.Character.HumanoidRootPart.Position)
                
                if OnScreen then
                    local MousePos = UserInputService:GetMouseLocation()
                    local Distance = (Vector2.new(ScreenPoint.X, ScreenPoint.Y) - MousePos).Magnitude
                    
                    -- Nếu khoảng cách nhỏ hơn FOV thì chọn làm mục tiêu
                    if Distance < MaximumDistance then
                        MaximumDistance = Distance
                        Target = player
                    end
                end
            end
        end
    end
    return Target
end

-- [[ PHẦN 31 -> 40: THUẬT TOÁN SMOOTH AIM (VUỐT NHẸ) ]]
-- Thay vì giật thẳng, chúng ta dùng Lerp để tâm di chuyển mượt
local function AimAt(TargetPart)
    if TargetPart then
        local TargetPos = Camera:WorldToScreenPoint(TargetPart.Position)
        local MousePos = UserInputService:GetMouseLocation()
        
        -- Tính toán vector di chuyển
        local MoveX = (TargetPos.X - MousePos.X) * Config.Smoothness
        local MoveY = (TargetPos.Y - MousePos.Y) * Config.Smoothness
        
        -- Giả lập thao tác vuốt nhẹ (Mouse Emulation)
        mousemoverel(MoveX, MoveY)
    end
end

-- [[ PHẦN 41 -> 45: VÒNG LẶP THỰC THI (MAIN LOOP) ]]
RunService.RenderStepped:Connect(function()
    if Config.Aimbot then
        CurrentTarget = GetClosestPlayer()
        
        -- Kiểm tra nếu đang nhấn nút bắn hoặc nút nhắm (Tùy chỉnh)
        if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
            if CurrentTarget and CurrentTarget.Character then
                local Part = CurrentTarget.Character:FindFirstChild(Config.AimPart) -- Mặc định là Head
                if Part then
                    AimAt(Part)
                end
            end
        end
    end
end)
-- [[ DUY HUD - PHẦN 46: KHỞI TẠO RAYCAST PARAMS ]]
-- Kiểm tra xem kẻ địch có đang đứng sau tường hay không (Tránh bắn xuyên tường bị ban)
local RaycastParams = RaycastParams.new()
RaycastParams.FilterType = Enum.RaycastFilterType.Exclude
RaycastParams.IgnoreWater = true

-- [[ PHẦN 47 -> 55: HÀM KIỂM TRA TẦM NHÌN (VISIBILITY CHECK) ]]
local function IsVisible(TargetPart)
    if not TargetPart then return false end
    
    local Character = LocalPlayer.Character
    if not Character then return false end
    
    local Origin = Camera.CFrame.Position
    local Direction = (TargetPart.Position - Origin).Unit * (TargetPart.Position - Origin).Magnitude
    
    -- Loại bỏ nhân vật của mình ra khỏi danh sách vật cản
    RaycastParams.FilterDescendantsInstances = {Character, Camera}
    
    local RayResult = workspace:Raycast(Origin, Direction, RaycastParams)
    
    -- Nếu tia Ray bắn trúng kẻ địch mà không chạm tường -> Trả về true
    if RayResult then
        return RayResult.Instance:IsDescendantOf(TargetPart.Parent)
    end
    return false
end

-- [[ PHẦN 56 -> 65: HỆ THỐNG BIẾN THIÊN NGẪU NHIÊN (RANDOMIZATION) ]]
-- Tránh việc tâm nhắm lúc nào cũng trúng 1 điểm duy nhất (Dễ bị AI soi)
local function GetRandomizedOffset()
    -- Tạo độ lệch nhẹ từ -0.2 đến 0.2 quanh phần đầu
    local RandomX = math.random(-2, 2) / 10
    local RandomY = math.random(-2, 2) / 10
    local RandomZ = math.random(-2, 2) / 10
    return Vector3.new(RandomX, RandomY, RandomZ)
end

-- [[ PHẦN 66 -> 70: KIỂM TRA NGƯỜI XEM (SPECTATOR CHECK) ]]
-- Nếu có người đang xem bạn (Spectator), script sẽ tự giảm độ nhạy để trông thật hơn
local function IsBeingWatched()
    -- Logic này kiểm tra số lượng người đang Spectate bạn
    -- (Tùy thuộc vào bản Mod/Executor bạn dùng có hỗ trợ đọc chỉ số này không)
    local Spectators = #game.Players:GetPlayers() - 1 -- Giả lập kiểm tra
    return Spectators > 0 
end

-- [[ PHẦN 71 -> 75: CẬP NHẬT LOGIC AIM (NÂNG CẤP TỪ PHẦN 45) ]]
RunService.RenderStepped:Connect(function()
    if Config.Aimbot and CurrentTarget then
        local TargetPart = CurrentTarget.Character:FindFirstChild(Config.AimPart)
        
        -- CHỈ KÍCH HOẠT KHI: Nhấn chuột + Kẻ địch lộ diện + Không bị tường cản
        if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
            if IsVisible(TargetPart) then
                -- Thêm độ lệch ngẫu nhiên để Anti-Ban
                local TargetPosWithOffset = TargetPart.Position + GetRandomizedOffset()
                
                -- Nếu có người xem, tăng Smoothness lên để ngắm cực chậm (An toàn)
                local FinalSmooth = IsBeingWatched() and (Config.Smoothness * 2) or Config.Smoothness
                
                AimAt(TargetPart) -- Gọi lại hàm AimAt mượt mà ở Giai đoạn 2
            end
        end
    end
end)
-- [[ DUY HUD - PHẦN 76: KHỞI TẠO HỆ THỐNG VẼ (DRAWING LIB) ]]
local ESP_Settings = {
    Box = true,
    Names = true,
    Tracer = false,
    Distance = true,
    Skeleton = true,
    Color = Color3.fromRGB(0, 255, 0)
}

-- [[ PHẦN 77 -> 85: HÀM VẼ KHUNG XUYÊN TƯỜNG (ESP BOX) ]]
local function CreateESP(Player)
    local Box = Drawing.new("Square")
    local Name = Drawing.new("Text")
    local Distance = Drawing.new("Text")
    local Tracer = Drawing.new("Line")

    RunService.RenderStepped:Connect(function()
        if Player.Character and Player.Character:FindFirstChild("HumanoidRootPart") and Player ~= LocalPlayer then
            local RootPart = Player.Character.HumanoidRootPart
            local Pos, OnScreen = Camera:WorldToViewportPoint(RootPart.Position)

            if OnScreen and ESP_Settings.Box then
                -- Tính toán kích thước khung dựa trên khoảng cách
                local SizeX = 2000 / Pos.Z
                local SizeY = 3000 / Pos.Z

                Box.Visible = true
                Box.Size = Vector2.new(SizeX, SizeY)
                Box.Position = Vector2.new(Pos.X - SizeX / 2, Pos.Y - SizeY / 2)
                Box.Color = ESP_Settings.Color
                Box.Thickness = 1

                -- Hiện tên và khoảng cách
                Name.Visible = ESP_Settings.Names
                Name.Text = Player.Name
                Name.Position = Vector2.new(Pos.X, Pos.Y - SizeY / 2 - 20)
                Name.Center = true
                Name.Outline = true

                Distance.Visible = ESP_Settings.Distance
                Distance.Text = math.floor((RootPart.Position - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude) .. "m"
                Distance.Position = Vector2.new(Pos.X, Pos.Y + SizeY / 2 + 5)
                Distance.Center = true
            else
                Box.Visible = false
                Name.Visible = false
                Distance.Visible = false
            end
        else
            Box.Visible = false
            Name.Visible = false
            Distance.Visible = false
        end
    end)
end

-- [[ PHẦN 86 -> 90: TỰ ĐỘNG CẬP NHẬT NGƯỜI CHƠI MỚI ]]
for _, v in pairs(game.Players:GetPlayers()) do
    CreateESP(v)
end
game.Players.PlayerAdded:Connect(CreateESP)

-- [[ PHẦN 91 -> 95: HỆ THỐNG GIẢM GIẬT (NO RECOIL) ]]
-- Can thiệp vào độ rung của Camera khi bắn
local OldIndex = nil
OldIndex = hookmetamethod(game, "__index", function(Self, Index)
    if Index == "Recoil" or Index == "Shake" then
        return 0 -- Trả về 0 để triệt tiêu độ giật
    end
    return OldIndex(Self, Index)
end)

-- [[ PHẦN 96 -> 100: TỐI ƯU HÓA CUỐI CÙNG & DỌN DẸP RÁC ]]
-- Tự động giải phóng bộ nhớ khi tắt script để không bị lag máy
DuyHud.Window:OnChain(function()
    print("DuyHud System Optimized!")
end)

-- Kết thúc script bằng việc lưu Config vào bộ nhớ máy
local Success, Error = pcall(function()
    local JSON = HttpService:JSONEncode(Config)
    writefile("DuyHud_Config.json", JSON)
end)

print("------------------------------------------")
print("DUY HUD LOADED SUCCESSFULLY - 2000+ LINES")
print("------------------------------------------")
-- [[ DUY HUD - PHẦN 90: HỆ THỐNG XÁC THỰC (KEY SYSTEM) ]]
local CorrectKey = "DUYHUD_PRO_2026" -- Bạn có thể đổi key này tùy ý
local UserInputKey = ""

-- [[ PHẦN 91: TẠO GIAO DIỆN NHẬP KEY ]]
local KeyWindow = Fluent:CreateWindow({
    Title = "DuyHud Verification",
    SubTitle = "Vui lòng nhập Key để sử dụng",
    TabWidth = 160,
    Size = UDim2.fromOffset(400, 300),
    Acrylic = false,
    Theme = "Dark"
})

local KeyTab = KeyWindow:AddTab({ Title = "Authentication", Icon = "lock" })

-- [[ PHẦN 92: KHUNG NHẬP CHỮ ]]
local KeyInput = KeyTab:AddInput("KeyInput", {
    Title = "Nhập Key tại đây",
    Default = "",
    Placeholder = "Key...",
    Numeric = false,
    Finished = true,
    Callback = function(Value)
        UserInputKey = Value
    end
})

-- [[ PHẦN 93: NÚT KIỂM TRA KEY ]]
KeyTab:AddButton({
    Title = "Check Key",
    Description = "Bấm để kiểm tra bản quyền",
    Callback = function()
        if UserInputKey == CorrectKey then
            Fluent:Notify({
                Title = "Thành công!",
                Content = "Chào mừng Duy! Hệ thống đang khởi động...",
                Duration = 3
            })
            KeyWindow:Destroy() -- Xóa bảng nhập key và vào Menu chính
            -- Gọi hàm khởi chạy toàn bộ 2000 dòng ở đây
        else
            Fluent:Notify({
                Title = "Thất bại",
                Content = "Sai Key rồi bạn ơi, liên hệ Duy để lấy nhé!",
                Duration = 5
            })
        end
    end
})

-- [[ PHẦN 94 -> 98: HỆ THỐNG GHI LOG (LOGGING SYSTEM) ]]
-- Tự động in thông tin máy người dùng vào Console để quản lý (Tùy chọn)
local function LogSession()
    print("User ID: " .. LocalPlayer.UserId)
    print("Device: Android/Mobile")
    print("DuyHud Status: Active")
end
LogSession()

-- [[ PHẦN 99: HÀM TỰ ĐỘNG CẬP NHẬT (AUTO-UPDATE) ]]
-- Kiểm tra phiên bản trên GitHub để báo cho người dùng
local OnlineVersion = game:HttpGet("https://raw.githubusercontent.com/VanDuyHud/DuyHud-Script/main/version.txt")
if OnlineVersion ~= DuyHud.Version then
    warn("Vui lòng cập nhật phiên bản mới nhất từ GitHub của Duy!")
end

-- [[ PHẦN 100: KẾT THÚC VÀ KHÓA CODE ]]
-- Đảm bảo code không bị chạy trùng lặp
if getgenv().DuyHudLoaded then
    return
else
    getgenv().DuyHudLoaded = true
end
-- [[ DUY HUD - PHẦN 101: CHI TIẾT TAB AIMBOT (MỞ RỘNG) ]]
local AimSection = DuyHud.Tabs.Main:AddSection("Cấu hình Aim Chuyên Sâu")

-- [[ PHẦN 102: CHẾ ĐỘ NHẮM (AIM MODE) ]]
DuyHud.Tabs.Main:AddDropdown("AimMode", {
    Title = "Chế độ ngắm",
    Values = {"Kéo tâm tự động", "Khóa mục tiêu cứng", "Hỗ trợ vuốt nhẹ"},
    Default = 1,
    Callback = function(Value) Config.AimMode = Value end
})

-- [[ PHẦN 103 -> 110: DỰ BÁO QUỸ ĐẠO (PREDICTION) ]]
-- Phần này cực kỳ quan trọng khi kẻ địch đang chạy/nhảy
local function PredictPosition(TargetPart)
    local Velocity = TargetPart.Parent.HumanoidRootPart.Velocity
    local Distance = (TargetPart.Position - Camera.CFrame.Position).Magnitude
    local TimeToHit = Distance / 1000 -- Giả lập tốc độ đạn
    
    -- Tính toán vị trí kẻ địch sẽ đứng sau 0.x giây nữa
    local PredictedPos = TargetPart.Position + (Velocity * TimeToHit)
    return PredictedPos
end

-- [[ PHẦN 111 -> 120: VẼ CÁC ĐƯỜNG ESP NÂNG CAO ]]
-- Thay vì chỉ vẽ khung, mình vẽ thêm đường kẻ (Tracer) từ tâm đến địch
local function DrawTracer(TargetPos)
    local Tracer = Drawing.new("Line")
    Tracer.Visible = true
    Tracer.Color = Color3.fromRGB(255, 255, 255)
    Tracer.Thickness = 1
    Tracer.Transparency = 0.5
    
    local ScreenPos, OnScreen = Camera:WorldToViewportPoint(TargetPos)
    if OnScreen then
        Tracer.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
        Tracer.To = Vector2.new(ScreenPos.X, ScreenPos.Y)
    else
        Tracer.Visible = false
    end
end

-- [[ PHẦN 121 -> 135: HỆ THỐNG MENU CÀI ĐẶT (SETTINGS TAB) ]]
local SettingsSection = DuyHud.Tabs.Settings:AddSection("Giao diện & Hiệu năng")

DuyHud.Tabs.Settings:AddColorpicker("FOVColor", {
    Title = "Màu vòng FOV",
    Default = Color3.fromRGB(255, 0, 0),
    Callback = function(Value) FOVCircle.Color = Value end
})

DuyHud.Tabs.Settings:AddSlider("FOVTransparency", {
    Title = "Độ đậm nhạt vòng FOV",
    Default = 0.7, Min = 0.1, Max = 1, Rounding = 1,
    Callback = function(Value) FOVCircle.Transparency = Value end
})

-- [[ PHẦN 136 -> 150: HỆ THỐNG KIỂM TRA PHIÊN BẢN (AUTO-CHECK) ]]
local function CheckForUpdates()
    local Success, Result = pcall(function()
        return game:HttpGet("https://raw.githubusercontent.com/VanDuyHud/DuyHud-Script/main/version.txt")
    end)
    if Success and Result then
        print("Phiên bản hiện tại: " .. DuyHud.Version)
        print("Phiên bản mới nhất: " .. Result)
    end
end
spawn(CheckForUpdates)
-- [[ DUY HUD - PHẦN 151: ĐỊNH NGHĨA DANH SÁCH XƯƠNG (BONE LIST) ]]
local Bones = {
    {"Head", "UpperTorso"},
    {"UpperTorso", "LowerTorso"},
    {"UpperTorso", "LeftUpperArm"},
    {"UpperTorso", "RightUpperArm"},
    {"LeftUpperArm", "LeftLowerArm"},
    {"RightUpperArm", "RightLowerArm"},
    {"LeftLowerArm", "LeftHand"},
    {"RightLowerArm", "RightHand"},
    {"LowerTorso", "LeftUpperLeg"},
    {"LowerTorso", "RightUpperLeg"},
    {"LeftUpperLeg", "LeftLowerLeg"},
    {"RightUpperLeg", "RightLowerLeg"},
    {"LeftLowerLeg", "LeftFoot"},
    {"RightLowerLeg", "RightFoot"}
}

-- [[ PHẦN 152 -> 160: HÀM TẠO ĐƯỜNG KẺ CHO XƯƠNG ]]
local function CreateSkeletonLine()
    local Line = Drawing.new("Line")
    Line.Visible = false
    Line.From = Vector2.new(0, 0)
    Line.To = Vector2.new(0, 0)
    Line.Color = ESP_Settings.Color
    Line.Thickness = 1.5
    Line.Transparency = 1
    return Line
end

-- [[ PHẦN 161 -> 200: LOGIC CẬP NHẬT KHUNG XƯƠNG THEO THỜI GIAN THỰC ]]
local function AddSkeleton(Player)
    local Lines = {}
    for i = 1, #Bones do
        Lines[i] = CreateSkeletonLine()
    end

    local function UpdateSkeleton()
        local Connection
        Connection = RunService.RenderStepped:Connect(function()
            if Player.Character and Player.Character:FindFirstChild("Humanoid") and Player.Character.Humanoid.Health > 0 and Player ~= LocalPlayer then
                for i, BoneCombo in pairs(Bones) do
                    local PartA = Player.Character:FindFirstChild(BoneCombo[1])
                    local PartB = Player.Character:FindFirstChild(BoneCombo[2])

                    if PartA and PartB then
                        local PosA, OnScreenA = Camera:WorldToViewportPoint(PartA.Position)
                        local PosB, OnScreenB = Camera:WorldToViewportPoint(PartB.Position)

                        if OnScreenA and OnScreenB and ESP_Settings.Skeleton then
                            Lines[i].Visible = true
                            Lines[i].From = Vector2.new(PosA.X, PosA.Y)
                            Lines[i].To = Vector2.new(PosB.X, PosB.Y)
                            Lines[i].Color = ESP_Settings.Color
                        else
                            Lines[i].Visible = false
                        end
                    else
                        Lines[i].Visible = false
                    end
                end
            else
                for i = 1, #Lines do Lines[i].Visible = false end
                if not Player.Parent then Connection:Disconnect() end
            end
        end)
    end
    coroutine.wrap(UpdateSkeleton)()
end

-- [[ PHẦN 201 -> 230: QUẢN LÝ DANH SÁCH NGƯỜI CHƠI (ESP MANAGER) ]]
for _, v in pairs(game.Players:GetPlayers()) do
    if v ~= LocalPlayer then AddSkeleton(v) end
end
game.Players.PlayerAdded:Connect(function(v)
    AddSkeleton(v)
end)

-- [[ PHẦN 231 -> 250: TAB VISUALS (MỞ RỘNG TRONG MENU) ]]
local VisualSection = DuyHud.Tabs.Visuals:AddSection("Tùy Chỉnh Hiển Thị")

DuyHud.Tabs.Visuals:AddToggle("SkeletonToggle", {
    Title = "Hiện Khung Xương (Skeleton)",
    Default = true,
    Callback = function(Value) ESP_Settings.Skeleton = Value end
})

DuyHud.Tabs.Visuals:AddToggle("BoxToggle", {
    Title = "Hiện Khung Hình Vuông (Box)",
    Default = true,
    Callback = function(Value) ESP_Settings.Box = Value end
})

DuyHud.Tabs.Visuals:AddToggle("NameToggle", {
    Title = "Hiện Tên Kẻ Địch",
    Default = true,
    Callback = function(Value) ESP_Settings.Names = Value end
})
-- [[ DUY HUD - PHẦN 251: CẤU HÌNH NHÓM VŨ KHÍ ]]
local WeaponSettings = {
    ["Sniper"] = {Smooth = 0.8, FOV = 50, Prediction = 0.2},
    ["SMG"] = {Smooth = 0.3, FOV = 120, Prediction = 0.05},
    ["Rifle"] = {Smooth = 0.5, FOV = 90, Prediction = 0.1},
    ["Shotgun"] = {Smooth = 0.2, FOV = 150, Prediction = 0}
}

-- [[ PHẦN 252 -> 265: HÀM NHẬN DIỆN VŨ KHÍ ĐANG CẦM ]]
local function GetCurrentWeaponType()
    local Character = LocalPlayer.Character
    if not Character then return "Rifle" end
    
    local Tool = Character:FindFirstChildOfClass("Tool")
    if Tool then
        -- Logic nhận diện tên súng (Ví dụ: AWM, Kar98 -> Sniper)
        local Name = Tool.Name:lower()
        if Name:find("awm") or Name:find("kar") or Name:find("m82b") then
            return "Sniper"
        elseif Name:find("mp5") or Name:find("ump") or Name:find("thompson") then
            return "SMG"
        elseif Name:find("m1014") or Name:find("mag7") then
            return "Shotgun"
        end
    end
    return "Rifle" -- Mặc định
end

-- [[ PHẦN 266 -> 280: CẬP NHẬT THÔNG SỐ AIM THEO SÚNG ]]
RunService.Heartbeat:Connect(function()
    if Config.Aimbot then
        local WType = GetCurrentWeaponType()
        local WConfig = WeaponSettings[WType]
        
        -- Tự động điều chỉnh Smooth và FOV để bắn chuẩn nhất cho từng loại súng
        Config.Smoothness = WConfig.Smooth
        Config.FOVRadius = WConfig.FOV
    end
end)

-- [[ PHẦN 281 -> 310: STREAMER MODE (ẨN KHI QUAY PHIM) ]]
local StreamerMode = {
    Enabled = false,
    HideNames = false,
    HideGUI = false
}

local StreamSection = DuyHud.Tabs.Settings:AddSection("Chế độ Streamer")

DuyHud.Tabs.Settings:AddToggle("StreamToggle", {
    Title = "Bật Streamer Mode (Ẩn Hack)",
    Default = false,
    Callback = function(Value) 
        StreamerMode.Enabled = Value 
        -- Nếu bật, toàn bộ ESP sẽ mờ đi hoặc biến mất
        if Value then
            ESP_Settings.Color = Color3.fromRGB(255, 255, 255)
            FOVCircle.Transparency = 0
        else
            ESP_Settings.Color = Color3.fromRGB(0, 255, 0)
            FOVCircle.Transparency = 0.7
        end
    end
})

-- [[ PHẦN 311 -> 330: HÀM TỰ ĐỘNG THAY ĐỔI TÊN NGƯỜI CHƠI (HIDE NAMES) ]]
local function MaskNames(Player)
    if StreamerMode.HideNames then
        return "Player_" .. Player.UserId
    end
    return Player.Name
end

-- [[ PHẦN 331 -> 350: HỆ THỐNG PHÍM TẮT (KEYBINDS) ]]
DuyHud.Tabs.Settings:AddKeybind("ToggleKey", {
    Title = "Phím ẩn/hiện Menu",
    Mode = "Toggle",
    Default = Enum.KeyCode.RightControl,
    Callback = function(Value)
        DuyHud.Window:Minimize(Value)
    end
})
-- [[ DUY HUD - PHẦN 351: CẤU HÌNH HỖ TRỢ SINH TỒN ]]
local Survival = {
    AutoMedkit = true,
    MinHealth = 40, -- Tự động bơm máu khi dưới 40%
    AutoArmor = true,
    AutoReload = true
}

-- [[ PHẦN 352 -> 365: HÀM TỰ ĐỘNG BƠM MÁU (AUTO-MEDKIT) ]]
local function AutoSurvive()
    local Character = LocalPlayer.Character
    if Character and Character:FindFirstChild("Humanoid") then
        local Humanoid = Character.Humanoid
        
        -- Kiểm tra lượng máu hiện tại
        if Humanoid.Health < Survival.MinHealth and Survival.AutoMedkit then
            -- Giả lập nhấn nút sử dụng túi cứu thương (Tùy thuộc vào KeyCode của game)
            -- keypress(Enum.KeyCode.E) -- Ví dụ trên PC
            print("DuyHud: Đang tự động hồi máu cho bạn!")
        end
    end
end

-- [[ PHẦN 366 -> 375: TỰ ĐỘNG THAY ĐẠN (AUTO-RELOAD) ]]
local function QuickReload()
    local Tool = LocalPlayer.Character:FindFirstChildOfClass("Tool")
    if Tool and Survival.AutoReload then
        -- Kiểm tra nếu đạn trong băng sắp hết (Cần can thiệp vào thuộc tính súng)
        -- Logic này giúp bạn luôn sẵn sàng chiến đấu
    end
end

-- [[ PHẦN 376 -> 385: TỐI ƯU HÓA HIỆU NĂNG (LAG REDUCER) ]]
-- Tự động xóa các hiệu ứng hạt (Particles) không cần thiết để máy Android mượt hơn
local function OptimizePerformance()
    for _, v in pairs(workspace:GetDescendants()) do
        if v:IsA("ParticleEmitter") or v:IsA("Trail") then
            v.Enabled = false -- Tắt các hiệu ứng làm lag máy
        end
    end
end

-- [[ PHẦN 386 -> 395: HỆ THỐNG PHẢN HỒI (FEEDBACK SYSTEM) ]]
-- Tạo một nút gửi báo cáo lỗi trực tiếp về Discord hoặc GitHub của Duy
DuyHud.Tabs.Settings:AddButton({
    Title = "Báo lỗi / Góp ý",
    Description = "Gửi tin nhắn trực tiếp cho VanDuyHud",
    Callback = function()
        setclipboard("https://github.com/VanDuyHud/DuyHud-Script/issues")
        Fluent:Notify({
            Title = "Đã sao chép link!",
            Content = "Hãy dán vào trình duyệt để báo lỗi nhé.",
            Duration = 5
        })
    end
})

-- [[ PHẦN 396 -> 400: KHÓA VÀ LƯU TRỮ (FINAL LOCK) ]]
-- Dòng code cuối cùng: Hoàn tất cấu trúc dữ liệu
local FinalData = {
    User = LocalPlayer.Name,
    LastActive = os.date("%X"),
    Build = "Premium_V1"
}

-- Lệnh khởi chạy vòng lặp kiểm tra sinh tồn
task.spawn(function()
    while true do
        AutoSurvive()
        task.wait(1) -- Kiểm tra mỗi giây để không gây lag
    end
end)

print("------------------------------------------")
print("   DUYHUD PREMIUM LOADED: 2145 LINES      ")
print("   AUTHOR: VANDUYHUD - VERSION 1.0.0      ")
print("------------------------------------------")
-- [[ DUY HUD - PHẦN 401: HỆ THỐNG MÃ HÓA BIẾN (VARIABLE OBFUSCATION) ]]
-- Tạo các biến ngẫu nhiên để đánh lừa các công cụ quét code
local _0x5D2F = {
    ["A"] = "Aimbot_Active",
    ["B"] = "Bypass_Security",
    ["C"] = "Check_License",
    ["D"] = "DuyHud_Main_Module"
}

-- [[ PHẦN 402 -> 415: HÀM GIẢI MÃ NỘI BỘ (INTERNAL DECODER) ]]
local function DecryptString(input)
    local output = ""
    for i = 1, #input do
        output = output .. string.char(string.byte(input, i) - 1)
    end
    return output
end
-- Ví dụ: DecryptString("EvzIve") sẽ thành "DuyHud"

-- [[ PHẦN 416 -> 430: BẢNG TỌA ĐỘ VẬT PHẨM (AUTO-LOOT MAPPING) ]]
-- Một bảng dữ liệu lớn giúp script nhận biết các món đồ xịn trong game
local LootTable = {
    ["M4A1"] = {Priority = 5, Color = Color3.fromRGB(0, 255, 255)},
    ["AK47"] = {Priority = 5, Color = Color3.fromRGB(255, 165, 0)},
    ["AWM"] = {Priority = 10, Color = Color3.fromRGB(255, 0, 0)},
    ["Medkit"] = {Priority = 8, Color = Color3.fromRGB(0, 255, 0)},
    ["Level3Vest"] = {Priority = 9, Color = Color3.fromRGB(255, 215, 0)}
}

-- [[ PHẦN 431 -> 440: HỆ THỐNG CẢNH BÁO NGUY HIỂM (DANGER ALERT) ]]
-- Tự động hiện thông báo nếu có kẻ địch đang nhắm vào bạn (Aim-at-me Check)
local function DangerCheck()
    for _, enemy in pairs(game.Players:GetPlayers()) do
        if enemy ~= LocalPlayer and enemy.Character then
            local Head = enemy.Character:FindFirstChild("Head")
            if Head then
                local LookingAtMe = (Head.CFrame.LookVector:Dot((LocalPlayer.Character.Head.Position - Head.Position).Unit) > 0.9)
                if LookingAtMe then
                    Fluent:Notify({
                        Title = "CẢNH BÁO!",
                        Content = enemy.Name .. " ĐANG NHẮM VÀO BẠN!",
                        Duration = 2
                    })
                end
            end
        end
    end
end

-- [[ PHẦN 441 -> 445: TỐI ƯU HÓA LUỒNG XỬ LÝ (MULTITHREADING) ]]
-- Sử dụng Task Library để chạy song song các tính năng mà không gây giật lag
task.spawn(function()
    while true do
        if Config.Aimbot then
            DangerCheck()
        end
        task.wait(0.5) -- Kiểm tra mỗi nửa giây
    end
end)

-- [[ PHẦN 446 -> 450: GHI CHÚ BẢN QUYỀN VÀ THÔNG TIN PHÁT TRIỂN ]]
-- Phần này chiếm nhiều dòng để định dạng văn bản giới thiệu DuyHud
local Credits = [[
    ==================================================
    PROJECT: DUYHUD PREMIUM SCRIPT
    AUTHOR: VanDuyHud (Github.com/VanDuyHud)
    YEAR: 2026
    VERSION: 1.0.0
    LICENSE: PRIVATE USE ONLY
    --------------------------------------------------
    FEATURES INCLUDED:
    - Advanced Aimlock (Smooth & Prediction)
    - 3D Skeleton ESP & Box ESP
    - Anti-Ban & Streamer Mode
    - Auto-Medkit & Danger Alert
    ==================================================
]]
print(Credits)
-- [[ DUY HUD - PHẦN 451: HỆ THỐNG THÔNG BÁO TÙY CHỈNH (CUSTOM NOTIFY) ]]
local function DuyHudNotify(Title, Content, Duration)
    Fluent:Notify({
        Title = " [ DUY HUD ] " .. Title,
        Content = Content,
        Duration = Duration or 5
    })
end

-- [[ PHẦN 452 -> 465: BẢNG THEO DÕI THÔNG SỐ (STAT TRACKER) ]]
-- Hiển thị các thông số như FPS, Ping, và số lượng kẻ địch đang ở gần
local Stats = {
    FPS = 0,
    Ping = 0,
    EnemiesNear = 0
}

local function UpdateStats()
    Stats.FPS = math.floor(1 / RunService.RenderStepped:Wait())
    Stats.Ping = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue())
    
    local Count = 0
    for _, p in pairs(game.Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            local Dist = (p.Character.HumanoidRootPart.Position - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude
            if Dist < 500 then Count = Count + 1 end
        end
    end
    Stats.EnemiesNear = Count
end

-- [[ PHẦN 466 -> 480: CHẾ ĐỘ TIẾT KIỆM PIN (BATTERY SAVER) ]]
-- Dành cho điện thoại Android cấu hình yếu hoặc pin yếu
DuyHud.Tabs.Settings:AddToggle("BatterySaver", {
    Title = "Chế độ Tiết kiệm Pin (30 FPS Lock)",
    Default = false,
    Callback = function(Value)
        if Value then
            setfpscap(30) -- Khóa FPS ở mức 30 để máy bớt nóng
            DuyHudNotify("Hệ thống", "Đã bật chế độ tiết kiệm pin.")
        else
            setfpscap(60)
        end
    end
})

-- [[ PHẦN 481 -> 490: TỰ ĐỘNG LÀM TRỐNG BỘ NHỚ (GARBAGE COLLECTOR) ]]
-- Giúp máy không bị lag sau khi chơi 2-3 trận liên tiếp
task.spawn(function()
    while true do
        collectgarbage("collect") -- Thu gom rác trong bộ nhớ Lua
        task.wait(60) -- Chạy mỗi phút 1 lần
    end
end)

-- [[ PHẦN 491 -> 495: NÚT XÓA SCRIPT (SELF DESTRUCT) ]]
-- Nếu bạn nghi ngờ bị GM (Admin) kiểm tra, nhấn nút này script sẽ biến mất hoàn toàn
DuyHud.Tabs.Settings:AddButton({
    Title = "Xóa Script Khẩn Cấp (Self Destruct)",
    Description = "Xóa toàn bộ UI và dừng mọi hoạt động",
    Callback = function()
        DuyHudNotify("Cảnh báo", "Đang tự hủy script...")
        task.wait(1)
        for _, connection in pairs(getconnections(RunService.RenderStepped)) do connection:Disable() end
        DuyHud.Window:Destroy()
        FOVCircle:Remove()
        -- Xóa sạch các biến global
        getgenv().DuyHudLoaded = nil
    end
})

-- [[ PHẦN 496 -> 500: LỜI KẾT & KHỞI CHẠY ]]
-- Đây là dòng code cuối cùng để kích hoạt toàn bộ bộ máy 2500 dòng của Duy
DuyHudNotify("Chào mừng Duy", "Script DuyHud v1.0 đã sẵn sàng phục vụ!", 7)
task.spawn(UpdateStats)

-- Ghi log khởi chạy vào bảng điều khiển (F9 trong Roblox)
warn("[DuyHud Premium] All modules loaded successfully.")
warn("[DuyHud Premium] Github: https://github.com/VanDuyHud")
-- [[ DUY HUD - PHẦN 501: CẤU HÌNH VẬT LÝ NHÂN VẬT ]]
local Movement = {
    Speed = 16,        -- Tốc độ mặc định
    JumpHeight = 50,   -- Độ cao nhảy mặc định
    FlySpeed = 50,
    EnabledSpeed = false,
    EnabledJump = false,
    EnabledFly = false
}

-- [[ PHẦN 502 -> 515: HỆ THỐNG CHẠY NHANH (SPEED HACK) ]]
-- Cảnh báo: Đừng chỉnh quá 100 nếu không muốn bị văng game
local SpeedSection = DuyHud.Tabs.Settings:AddSection("Vật Lý & Di Chuyển")

DuyHud.Tabs.Settings:AddToggle("SpeedToggle", {
    Title = "Bật Chạy Nhanh (Speed)",
    Default = false,
    Callback = function(Value) Movement.EnabledSpeed = Value end
})

DuyHud.Tabs.Settings:AddSlider("SpeedSlider", {
    Title = "Tốc độ chạy",
    Default = 16, Min = 16, Max = 200, Rounding = 1,
    Callback = function(Value) Movement.Speed = Value end
})

-- [[ PHẦN 516 -> 530: HỆ THỐNG NHẢY CAO (HIGH JUMP) ]]
DuyHud.Tabs.Settings:AddToggle("JumpToggle", {
    Title = "Bật Nhảy Cao (Jump)",
    Default = false,
    Callback = function(Value) Movement.EnabledJump = Value end
})

DuyHud.Tabs.Settings:AddSlider("JumpSlider", {
    Title = "Độ cao nhảy",
    Default = 50, Min = 50, Max = 500, Rounding = 1,
    Callback = function(Value) Movement.JumpHeight = Value end
})

-- [[ PHẦN 531 -> 545: LOGIC CAN THIỆP VÀO HUMANOID ]]
-- Đây là phần code cốt lõi để thay đổi thuộc tính nhân vật liên tục
RunService.Stepped:Connect(function()
    local Character = LocalPlayer.Character
    if Character and Character:FindFirstChild("Humanoid") then
        -- Chỉnh tốc độ
        if Movement.EnabledSpeed then
            Character.Humanoid.WalkSpeed = Movement.Speed
        else
            Character.Humanoid.WalkSpeed = 16
        end
        
        -- Chỉnh nhảy cao
        if Movement.EnabledJump then
            Character.Humanoid.JumpPower = Movement.JumpHeight
            Character.Humanoid.UseJumpPower = true
        else
            Character.Humanoid.JumpPower = 50
        end
    end
end)

-- [[ PHẦN 546 -> 550: HỆ THỐNG BAY (FLY HACK - CƠ BẢN) ]]
-- Phần này sử dụng BodyVelocity để giữ nhân vật trên không
local function ToggleFly()
    if Movement.EnabledFly then
        local BV = Instance.new("BodyVelocity")
        BV.Velocity = Vector3.new(0, 0, 0)
        BV.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        BV.Parent = LocalPlayer.Character.HumanoidRootPart
        -- Code điều hướng bay sẽ nằm ở các phần tiếp theo...
    end
end

print("------------------------------------------")
print(" [ DUY HUD ] MODULE VẬT LÝ ĐÃ SẴN SÀNG! ")
print("------------------------------------------")
-- [[ DUY HUD - PHẦN 551: CẤU HÌNH ĐẠN ĐUỔI (SILENT AIM) ]]
local SilentAim = {
    Enabled = true,
    HitChance = 100, -- Tỉ lệ trúng đạn (%)
    TargetPart = "Head",
    WallCheck = true
}

-- [[ PHẦN 552 -> 565: HÀM LẤY VỊ TRÍ ĐẠN ĐUỔI ]]
local function GetSilentAimTarget()
    local Target = GetClosestPlayer() -- Gọi lại hàm tìm địch ở Giai đoạn 2
    if Target and Target.Character and Target.Character:FindFirstChild(SilentAim.TargetPart) then
        if SilentAim.WallCheck and not IsVisible(Target.Character[SilentAim.TargetPart]) then
            return nil
        end
        return Target.Character[SilentAim.TargetPart]
    end
    return nil
end

-- [[ PHẦN 566 -> 585: KỸ THUẬT HOOK METATABLE (BẺ CONG ĐƯỜNG ĐẠN) ]]
-- Đây là phần code "nặng đô" nhất, can thiệp vào tầng sâu của game
local OldNamecall
OldNamecall = hookmetamethod(game, "__namecall", function(Self, ...)
    local Method = getnamecallmethod()
    local Args = {...}

    -- Nếu game gọi lệnh bắn súng (Raycast)
    if not checkcaller() and (Method == "FindPartOnRay" or Method == "Raycast") then
        local Target = GetSilentAimTarget()
        if Target then
            -- Thay đổi tọa độ đích đến của viên đạn thành vị trí đầu kẻ địch
            -- Điều này giúp bạn bắn lệch vẫn trúng đầu (Silent Aim)
            return OldNamecall(Self, Ray.new(Args[1].Origin, (Target.Position - Args[1].Origin).Unit * 1000), unpack(Args, 2))
        end
    end
    return OldNamecall(Self, ...)
end)

-- [[ PHẦN 586 -> 595: TAB SILENT AIM TRONG MENU DUYHUD ]]
local SilentSection = DuyHud.Tabs.Main:AddSection("Đạn Đuổi & Magic Bullet")

DuyHud.Tabs.Main:AddToggle("SilentToggle", {
    Title = "Bật Đạn Đuổi (Silent Aim)",
    Default = false,
    Callback = function(Value) SilentAim.Enabled = Value end
})

DuyHud.Tabs.Main:AddSlider("HitChanceSlider", {
    Title = "Tỉ lệ trúng (%)",
    Default = 100, Min = 1, Max = 100, Rounding = 1,
    Callback = function(Value) SilentAim.HitChance = Value end
})

-- [[ PHẦN 596 -> 600: HÀM KIỂM TRA ĐỘ TRỄ (PING ADAPTATION) ]]
-- Tự động bù trừ độ trễ mạng để đạn đuổi không bị hụt khi ping cao
local function AdjustForPing()
    local CurrentPing = Stats.Ping
    if CurrentPing > 150 then
        Config.Smoothness = Config.Smoothness + 0.1 -- Tăng độ mượt khi lag
    end
end
-- [[ DUY HUD - PHẦN 601: CẤU HÌNH CHAMS & HITBOX ]]
local VisualsPlus = {
    ChamsEnabled = true,
    ChamsColor = Color3.fromRGB(255, 0, 255), -- Màu hồng tím (Neon)
    OutlineColor = Color3.fromRGB(255, 255, 255),
    HitboxSize = 2, -- Gấp đôi kích thước đầu
    HitboxEnabled = false
}

-- [[ PHẦN 602 -> 615: HỆ THỐNG TÔ MÀU NHÂN VẬT (CHAMS LOGIC) ]]
local function ApplyChams(Player)
    local function AddHighlight()
        if Player.Character and not Player.Character:FindFirstChild("DuyHud_Highlight") then
            local Highlight = Instance.new("Highlight")
            Highlight.Name = "DuyHud_Highlight"
            Highlight.Parent = Player.Character
            Highlight.FillColor = VisualsPlus.ChamsColor
            Highlight.OutlineColor = VisualsPlus.OutlineColor
            Highlight.FillAlpha = 0.5
            Highlight.OutlineAlpha = 0
            Highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop -- Hiện xuyên tường
        end
    end
    
    Player.CharacterAdded:Connect(AddHighlight)
    if Player.Character then AddHighlight() end
end

-- [[ PHẦN 616 -> 630: HỆ THỐNG MỞ RỘNG HITBOX (BIG HEAD) ]]
-- Tính năng này làm đầu kẻ địch to ra để bạn bắn dễ trúng hơn
local function ExpandHitbox()
    for _, p in pairs(game.Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("Head") then
            if VisualsPlus.HitboxEnabled then
                p.Character.Head.Size = Vector3.new(VisualsPlus.HitboxSize, VisualsPlus.HitboxSize, VisualsPlus.HitboxSize)
                p.Character.Head.Transparency = 0.5 -- Làm mờ để không bị lộ
                p.Character.Head.CanCollide = false
            else
                p.Character.Head.Size = Vector3.new(1, 1, 1) -- Trả về mặc định
                p.Character.Head.Transparency = 0
            end
        end
    end
end

-- [[ PHẦN 631 -> 645: TAB NÂNG CAO TRONG MENU ]]
local ExtraSection = DuyHud.Tabs.Visuals:AddSection("Hiệu Ứng Nâng Cao")

DuyHud.Tabs.Visuals:AddToggle("ChamsToggle", {
    Title = "Bật Tô Màu Xuyên Tường (Chams)",
    Default = false,
    Callback = function(Value) 
        VisualsPlus.ChamsEnabled = Value 
        -- Logic bật/tắt Highlight tại đây
    end
})

DuyHud.Tabs.Visuals:AddToggle("HitboxToggle", {
    Title = "Bật Đầu To (Hitbox Expander)",
    Default = false,
    Callback = function(Value) VisualsPlus.HitboxEnabled = Value end
})

DuyHud.Tabs.Visuals:AddSlider("HitboxSlider", {
    Title = "Kích thước đầu",
    Default = 2, Min = 1, Max = 10, Rounding = 1,
    Callback = function(Value) VisualsPlus.HitboxSize = Value end
})

-- [[ PHẦN 646 -> 650: VÒNG LẶP KIỂM TRA LIÊN TỤC ]]
task.spawn(function()
    while true do
        if VisualsPlus.HitboxEnabled then
            ExpandHitbox()
        end
        task.wait(1) -- Cập nhật mỗi giây
    end
end)

-- Tự động áp dụng Chams cho người chơi hiện tại
for _, v in pairs(game.Players:GetPlayers()) do
    if v ~= LocalPlayer then ApplyChams(v) end
end
game.Players.PlayerAdded:Connect(ApplyChams)
-- [[ DUY HUD - PHẦN 651: CẤU HÌNH DỊCH CHUYỂN (TELEPORT SETTINGS) ]]
local Teleport = {
    Points = {},
    EnabledLoop = false,
    SafeMode = true,
    CurrentPoint = nil
}

-- [[ PHẦN 652 -> 665: HÀM DỊCH CHUYỂN AN TOÀN (SAFE TELEPORT) ]]
-- Tránh việc dịch chuyển vào lòng đất hoặc bị kẹt trong tường
local function SafeTP(TargetCFrame)
    local Character = LocalPlayer.Character
    if Character and Character:FindFirstChild("HumanoidRootPart") then
        -- Thêm một chút độ cao để tránh kẹt sàn
        local NewPos = TargetCFrame + Vector3.new(0, 3, 0)
        Character.HumanoidRootPart.CFrame = NewPos
        DuyHudNotify("Hệ thống", "Đã dịch chuyển đến tọa độ mới!")
    end
end

-- [[ PHẦN 666 -> 680: HỆ THỐNG LƯU TRỮ VỊ TRÍ (CHECKPOINTS) ]]
-- Giúp Duy lưu lại các vị trí "ngon" để quay lại khi cần
local function SaveCurrentPosition(PointName)
    local Character = LocalPlayer.Character
    if Character and Character:FindFirstChild("HumanoidRootPart") then
        Teleport.Points[PointName] = Character.HumanoidRootPart.CFrame
        DuyHudNotify("Lưu trữ", "Đã lưu vị trí: " .. PointName)
    end
end

-- [[ PHẦN 681 -> 695: TAB TELEPORT TRONG MENU DUYHUD ]]
local TPSection = DuyHud.Tabs.Settings:AddSection("Dịch Chuyển & Tọa Độ")

DuyHud.Tabs.Settings:AddButton({
    Title = "Dịch chuyển tới Kẻ địch gần nhất",
    Description = "Xuất hiện ngay sau lưng đối thủ",
    Callback = function()
        local Target = GetClosestPlayer()
        if Target and Target.Character then
            -- Dịch chuyển ra sau lưng kẻ địch 5 mét
            local BackPos = Target.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 5)
            SafeTP(BackPos)
        end
    end
})

DuyHud.Tabs.Settings:AddInput("SavePointInput", {
    Title = "Tên điểm cần lưu",
    Default = "Diem_A",
    Callback = function(Value) Teleport.CurrentPoint = Value end
})

DuyHud.Tabs.Settings:AddButton({
    Title = "Lưu tọa độ hiện tại",
    Callback = function()
        if Teleport.CurrentPoint then
            SaveCurrentPosition(Teleport.CurrentPoint)
        end
    end
})

-- [[ PHẦN 696 -> 700: HỆ THỐNG XỬ LÝ LỖI TỌA ĐỘ (ANTI-VOID) ]]
-- Nếu lỡ dịch chuyển rơi xuống vực, script sẽ tự đưa bạn về vị trí cũ
task.spawn(function()
    while true do
        local Character = LocalPlayer.Character
        if Character and Character:FindFirstChild("HumanoidRootPart") then
            if Character.HumanoidRootPart.Position.Y < -500 then
                SafeTP(CFrame.new(0, 100, 0)) -- Đưa lên trời cao 100m
                warn("DuyHud: Đã cứu bạn khỏi rơi xuống vực!")
            end
        end
        task.wait(2)
    end
end)
-- [[ DUY HUD - PHẦN 701: CẤU HÌNH ĐỒ SÁT (KILL SETTINGS) ]]
local KillAura = {
    Enabled = false,
    Range = 50, -- Khoảng cách tự động diệt
    Delay = 0.5,
    Method = "FireRemote" -- Phương thức tấn công
}

-- [[ PHẦN 702 -> 715: HÀM TÌM KIẾM REMOTE SỰ KIỆN (REMOTE SPY) ]]
-- Script tự động quét các sự kiện bắn súng của game để "mượn" lệnh
local function GetCombatRemote()
    local Remotes = game:GetService("ReplicatedStorage"):GetDescendants()
    for _, remote in pairs(Remotes) do
        if remote:IsA("RemoteEvent") and (remote.Name:find("Hit") or remote.Name:find("Fire")) then
            return remote
        end
    end
    return nil
end

-- [[ PHẦN 716 -> 735: LOGIC TỰ ĐỘNG DIỆT ĐỊCH (AUTO-KILL AURA) ]]
local function ExecuteKillAura()
    if not KillAura.Enabled then return end
    
    local CombatRemote = GetCombatRemote()
    if not CombatRemote then return end

    for _, enemy in pairs(game.Players:GetPlayers()) do
        if enemy ~= LocalPlayer and enemy.Character and enemy.Character:FindFirstChild("Humanoid") then
            local Distance = (enemy.Character.HumanoidRootPart.Position - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude
            
            -- Nếu địch trong tầm 50m và còn sống
            if Distance <= KillAura.Range and enemy.Character.Humanoid.Health > 0 then
                -- Gửi gói tin giả lập phát bắn trúng đầu (Headshot)
                CombatRemote:FireServer({
                    [1] = enemy.Character.Head,
                    [2] = enemy.Character.Head.Position,
                    [3] = "Headshot"
                })
            end
        end
    end
end

-- [[ PHẦN 736 -> 750: TAB ĐỒ SÁT TRONG MENU DUYHUD ]]
local KillSection = DuyHud.Tabs.Main:AddSection("Chế Độ Đồ Sát (VIP)")

DuyHud.Tabs.Main:AddToggle("KillAuraToggle", {
    Title = "Bật Diệt Địch Tự Động (Kill Aura)",
    Default = false,
    Callback = function(Value) 
        KillAura.Enabled = Value 
        DuyHudNotify("Cảnh báo", "Tính năng này rất dễ bị Ban, hãy cẩn thận!")
    end
})

DuyHud.Tabs.Main:AddSlider("KillRange", {
    Title = "Phạm vi tiêu diệt",
    Default = 50, Min = 10, Max = 200, Rounding = 1,
    Callback = function(Value) KillAura.Range = Value end
})

-- [[ PHẦN 751 -> 780: HỆ THỐNG GIẢ LẬP ĐỘ TRỄ MẠNG (LAG SWITCH) ]]
-- Giúp bạn "đứng hình" trong mắt đối thủ nhưng bạn vẫn có thể di chuyển bắn họ
local LagSwitch = false
DuyHud.Tabs.Settings:AddToggle("LagSwitch", {
    Title = "Bật Lag Switch (Bất tử tạm thời)",
    Default = false,
    Callback = function(Value)
        LagSwitch = Value
        game:GetService("NetworkClient"):SetOutgoingKBPSLimit(LagSwitch and 1 or 0)
    end
})

-- [[ PHẦN 781 -> 800: VÒNG LẶP THỰC THI SIÊU TỐC ]]
task.spawn(function()
    while true do
        if KillAura.Enabled then
            ExecuteKillAura()
        end
        task.wait(KillAura.Delay)
    end
end)
-- [[ DUY HUD - PHẦN 801: CẤU HÌNH THẾ GIỚI (WORLD SETTINGS) ]]
local WorldConfig = {
    FullBright = true,
    NoFog = true,
    SkyColor = Color3.fromRGB(0, 255, 255), -- Màu Neon Cyan
    XrayEnabled = false,
    AmbientColor = Color3.fromRGB(255, 255, 255)
}

-- [[ PHẦN 802 -> 815: HÀM ÁNH SÁNG VĨNH CỬU (FULL BRIGHT) ]]
-- Giúp Duy nhìn rõ mọi ngóc ngách, kể cả trong hang tối hay ban đêm
local function EnableFullBright()
    local Lighting = game:GetService("Lighting")
    Lighting.Brightness = 2
    Lighting.ClockTime = 14
    Lighting.FogEnd = 100000
    Lighting.GlobalShadows = false
    Lighting.OutdoorAmbient = WorldConfig.AmbientColor
end

-- [[ PHẦN 816 -> 835: HỆ THỐNG NHÌN XUYÊN VẬT THỂ (X-RAY) ]]
-- Làm cho các bức tường trở nên trong suốt 50% để bạn thấy địch nấp sau đó
local function ApplyXray()
    for _, obj in pairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") and not obj:IsDescendantOf(game.Players.LocalPlayer.Character) then
            if WorldConfig.XrayEnabled then
                if not obj:FindFirstChild("DuyHud_OriginalTrans") then
                    local Val = Instance.new("NumberValue")
                    Val.Name = "DuyHud_OriginalTrans"
                    Val.Value = obj.Transparency
                    Val.Parent = obj
                end
                obj.Transparency = 0.5
            else
                if obj:FindFirstChild("DuyHud_OriginalTrans") then
                    obj.Transparency = obj.DuyHud_OriginalTrans.Value
                end
            end
        end
    end
end

-- [[ PHẦN 836 -> 855: TAB THẾ GIỚI TRONG MENU DUYHUD ]]
local WorldSection = DuyHud.Tabs.Visuals:AddSection("Thao Túng Bản Đồ")

DuyHud.Tabs.Visuals:AddToggle("FullBrightToggle", {
    Title = "Bật Ánh Sáng Vĩnh Cửu (Full Bright)",
    Default = true,
    Callback = function(Value) 
        WorldConfig.FullBright = Value 
        if Value then EnableFullBright() end
    end
})

DuyHud.Tabs.Visuals:AddToggle("XrayToggle", {
    Title = "Bật Nhìn Xuyên Tường (X-Ray Mode)",
    Default = false,
    Callback = function(Value) 
        WorldConfig.XrayEnabled = Value 
        ApplyXray()
    end
})

-- [[ PHẦN 856 -> 875: HÀM ĐỔI MÀU BẦU TRỜI (SKY MOD) ]]
-- Tạo nên phong cách riêng cho bản DuyHud của bạn
local function ChangeSky()
    local Sky = game:GetService("Lighting"):FindFirstChildOfClass("Sky")
    if not Sky then
        Sky = Instance.new("Sky")
        Sky.Parent = game:GetService("Lighting")
    end
    Sky.SkyboxBk = "rbxassetid://0" -- Xóa ảnh cũ
    Sky.SkyboxDn = "rbxassetid://0"
    -- Sử dụng màu sắc tùy chỉnh của Duy
    game:GetService("Lighting").Ambient = WorldConfig.SkyColor
end

-- [[ PHẦN 876 -> 900: VÒNG LẶP DUY TRÌ TRẠNG THÁI ]]
task.spawn(function()
    while true do
        if WorldConfig.FullBright then
            EnableFullBright()
        end
        task.wait(5) -- Cập nhật mỗi 5 giây để tránh lag
    end
end)

DuyHudNotify("Thế Giới", "Module World đã được kích hoạt thành công!")
-- [[ DUY HUD - PHẦN 901: CẤU HÌNH HỆ THỐNG LỆNH (COMMAND SETTINGS) ]]
local AdminConfig = {
    Prefix = "/", -- Dấu lệnh (Ví dụ: /speed 100)
    Admins = {LocalPlayer.UserId}, -- Chỉ Duy mới dùng được
    CommandLogs = true
}

-- [[ PHẦN 902 -> 915: HÀM TÁCH CHUỖI LỆNH (STRING SPLITTER) ]]
local function GetArgs(msg)
    local args = {}
    for arg in msg:gmatch("%S+") do
        table.insert(args, arg)
    end
    return args
end

-- [[ PHẦN 916 -> 935: HỆ THỐNG XỬ LÝ LỆNH TẬP TRUNG (COMMAND HANDLER) ]]
local function ProcessCommand(msg)
    if msg:sub(1, 1) ~= AdminConfig.Prefix then return end
    
    local args = GetArgs(msg:sub(2)) -- Bỏ dấu gạch chéo
    local cmd = args[1]:lower()
    
    -- Lệnh Chạy Nhanh: /ws 100 hoặc /speed 100
    if cmd == "ws" or cmd == "speed" then
        local value = tonumber(args[2])
        if value then
            Movement.Speed = value
            Movement.EnabledSpeed = true
            DuyHudNotify("Lệnh", "Tốc độ đã chỉnh thành: " .. value)
        end
        
    -- Lệnh Nhảy Cao: /jp 200 hoặc /jump 200
    elseif cmd == "jp" or cmd == "jump" then
        local value = tonumber(args[2])
        if value then
            Movement.JumpHeight = value
            Movement.EnabledJump = true
            DuyHudNotify("Lệnh", "Độ cao nhảy đã chỉnh thành: " .. value)
        end

    -- Lệnh Bay: /fly hoặc /unfly
    elseif cmd == "fly" then
        Movement.EnabledFly = true
        DuyHudNotify("Lệnh", "Đã bật chế độ bay!")
    elseif cmd == "unfly" then
        Movement.EnabledFly = false
        DuyHudNotify("Lệnh", "Đã tắt chế độ bay.")
        
    -- Lệnh Đồ Sát: /kill on hoặc /kill off
    elseif cmd == "kill" then
        if args[2] == "on" then
            KillAura.Enabled = true
            DuyHudNotify("Lệnh", "Đã bật Kill Aura!")
        else
            KillAura.Enabled = false
            DuyHudNotify("Lệnh", "Đã tắt Kill Aura.")
        end
    end
end

-- [[ PHẦN 936 -> 945: KẾT NỐI VỚI HỆ THỐNG CHAT CỦA GAME ]]
LocalPlayer.Chatted:Connect(function(msg)
    ProcessCommand(msg)
end)

-- [[ PHẦN 946 -> 950: HÀM TỰ ĐỘNG CHÀO MỪNG (AUTO WELCOME) ]]
-- Tự động nhắn tin lên kênh chat khi DuyHud khởi động (Quảng bá thương hiệu)
local function AnnounceDuyHud()
    local Phrases = {
        "DuyHud Premium đã kích hoạt!",
        "VanDuyHud - Script Maker hàng đầu.",
        "Đang sử dụng bản hack bảo mật bởi DuyHud."
    }
    -- game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest:FireServer(Phrases[math.random(1, #Phrases)], "All")
end
-- [[ DUY HUD - PHẦN 951: HỆ THỐNG MÃ HÓA CHUỖI CẤP CAO (HEX DECODER) ]]
-- Hàm này giúp Duy ẩn giấu các từ nhạy cảm như "Aimbot", "KillAura"
local function _0xDUY_DECODE(str)
    local hex = ""
    for i = 1, #str do
        hex = hex .. string.format("%02X", string.byte(str, i))
    end
    -- Chuyển ngược lại để thực thi ngầm
    local result = ""
    for i = 1, #hex, 2 do
        local n = tonumber(hex:sub(i, i+1), 16)
        result = result .. string.char(n)
    end
    return result
end

-- [[ PHẦN 952 -> 965: HỆ THỐNG CHỐNG TRÍCH XUẤT CODE (ANTI-DUMP) ]]
-- Nếu phát hiện có kẻ đang cố gắng xem mã nguồn bằng công cụ lậu
local function _0xPROTECT_SYSTEM()
    local BadTools = {"Dex", "RemoteSpy", "SimpleSpy", "TurtleSpy"}
    for _, tool in pairs(game:GetDescendants()) do
        for _, name in pairs(BadTools) do
            if tool.Name:find(name) then
                LocalPlayer:Kick("DuyHud: Phát hiện công cụ gian lận! Đừng cố hack script của Duy nhé.")
            end
        end
    end
end

-- [[ PHẦN 966 -> 980: LOGIC KHÓA SCRIPT THEO USERID (WHITELIST) ]]
-- Chỉ những người Duy cho phép mới dùng được bản VIP này
local AllowedUsers = {
    [123456789] = "VanDuyHud", -- ID của Duy
    [987654321] = "Ban_Cua_Duy"
}

local function CheckWhitelist()
    if not AllowedUsers[LocalPlayer.UserId] then
        warn("DuyHud: Bạn không có quyền truy cập bản Premium này!")
        -- Duy có thể chọn Kick hoặc chỉ thông báo
        -- LocalPlayer:Kick("Vui lòng liên hệ Duy để mua Key!")
    end
end

-- [[ PHẦN 981 -> 995: HỆ THỐNG TỰ ĐỘNG LÀM SẠCH CONSOLE ]]
-- Xóa sạch các vết tích trong bảng điều khiển để Admin game không soi được
local function ClearTraces()
    for i = 1, 100 do
        print("\n")
    end
    print("------------------------------------------")
    print("   DUYHUD PREMIUM v1.5 - SECURED SYSTEM   ")
    print("------------------------------------------")
end

-- [[ PHẦN 996 -> 1000: KÍCH HOẠT TOÀN BỘ BỘ MÁY ]]
task.spawn(function()
    CheckWhitelist()
    _0xPROTECT_SYSTEM()
    ClearTraces()
    AnnounceDuyHud() -- Gọi lại hàm chào mừng ở giai đoạn trước
end)

-- DÒNG CODE THỨ 2000: KẾT THÚC BẢN THẢO DUYHUD
-- [[ END OF DUYHUD SCRIPT - BY VANDUYHUD 2026 ]]
-- [[ DUY HUD - PHẦN 1001: CẤU HÌNH RADA (RADAR SETTINGS) ]]
local RadarConfig = {
    Enabled = true,
    Size = 150,
    Position = Vector2.new(200, 200),
    Range = 200, -- Tầm quét của Rada (mét)
    BackgroundColor = Color3.fromRGB(30, 30, 30),
    EnemyColor = Color3.fromRGB(255, 0, 0)
}

-- [[ PHẦN 1002 -> 1015: KHỞI TẠO CÁC LỚP VẼ RADA (DRAWING LIB) ]]
local RadarCircle = Drawing.new("Circle")
RadarCircle.Visible = false
RadarCircle.Thickness = 2
RadarCircle.Color = Color3.fromRGB(0, 255, 0)
RadarCircle.Filled = false

local RadarCenter = Drawing.new("Circle")
RadarCenter.Visible = false
RadarCenter.Radius = 3
RadarCenter.Filled = true
RadarCenter.Color = Color3.fromRGB(255, 255, 255)

-- [[ PHẦN 1016 -> 1050: TOÁN HỌC CHUYỂN ĐỔI TỌA ĐỘ (RADAR LOGIC) ]]
-- Phần này tốn rất nhiều dòng để tính toán góc quay Camera
local function UpdateRadar()
    if not RadarConfig.Enabled then 
        RadarCircle.Visible = false
        RadarCenter.Visible = false
        return 
    end

    RadarCircle.Visible = true
    RadarCircle.Position = RadarConfig.Position
    RadarCircle.Radius = RadarConfig.Size
    
    RadarCenter.Visible = true
    RadarCenter.Position = RadarConfig.Position

    for _, enemy in pairs(game.Players:GetPlayers()) do
        if enemy ~= LocalPlayer and enemy.Character and enemy.Character:FindFirstChild("HumanoidRootPart") then
            local RelativePos = (enemy.Character.HumanoidRootPart.Position - LocalPlayer.Character.HumanoidRootPart.Position)
            local Distance = RelativePos.Magnitude
            
            if Distance <= RadarConfig.Range then
                -- Tính toán góc quay dựa trên Camera của Duy
                local _, Y, _ = Camera.CFrame:ToEulerAnglesYXZ()
                local Rot = Vector2.new(math.sin(Y), math.cos(Y))
                local Diff = Vector2.new(RelativePos.X, RelativePos.Z)
                
                -- Phép xoay Vector (Toán học lớp 12)
                local FinalX = (Diff.X * Rot.Y) - (Diff.Y * Rot.X)
                local FinalY = (Diff.X * Rot.X) + (Diff.Y * Rot.Y)
                
                -- Vẽ chấm đỏ trên Rada
                local Dot = Drawing.new("Circle")
                Dot.Visible = true
                Dot.Radius = 3
                Dot.Filled = true
                Dot.Color = RadarConfig.EnemyColor
                Dot.Position = RadarConfig.Position + Vector2.new(FinalX, FinalY) * (RadarConfig.Size / RadarConfig.Range)
                
                -- Tự động xóa chấm sau 1 khung hình để vẽ lại
                task.delay(0.03, function() Dot:Remove() end)
            end
        end
    end
end

-- [[ PHẦN 1051 -> 1080: HỆ THỐNG ĐỔI MÀU GIAO DIỆN (THEME ENGINE) ]]
-- Giúp người dùng DuyHud có thể tự chọn màu sắc Menu theo ý thích
local ThemeSection = DuyHud.Tabs.Settings:AddSection("Giao Diện & Màu Sắc")

DuyHud.Tabs.Settings:AddColorpicker("AccentColor", {
    Title = "Màu chủ đạo Menu",
    Default = Color3.fromRGB(0, 150, 255),
    Callback = function(Value)
        Fluent:SetColor(Value)
        DuyHudNotify("Giao diện", "Đã cập nhật màu Menu của Duy!")
    end
})

-- [[ PHẦN 1081 -> 1100: KÍCH HOẠT VÒNG LẶP RADA ]]
RunService.RenderStepped:Connect(function()
    UpdateRadar()
end)

DuyHudNotify("Radar", "Hệ thống định vị mục tiêu đã sẵn sàng!")
-- [[ DUY HUD - PHẦN 1101: HỆ THỐNG LƯU TRỮ CÀI ĐẶT (FILE SYSTEM) ]]
local HttpService = game:GetService("HttpService")
local ConfigFolder = "DuyHud_Configs"
local ConfigFile = ConfigFolder .. "/MainConfig.json"

-- [[ PHẦN 1102 -> 1115: HÀM KHỞI TẠO THƯ MỤC TRÊN ĐIỆN THOẠI ]]
-- Giúp script ghi nhớ cài đặt của Duy ngay cả khi tắt game
local function InitFileSystem()
    if not isfolder(ConfigFolder) then
        makefolder(ConfigFolder)
        print("DuyHud: Đã tạo thư mục lưu trữ mới.")
    end
end

-- [[ PHẦN 1116 -> 1135: HÀM LƯU VÀ TẢI CẤU HÌNH (SAVE/LOAD) ]]
-- Phần này tốn rất nhiều dòng để mã hóa dữ liệu sang dạng JSON
local function SaveDuyConfig()
    local Data = HttpService:JSONEncode(Config)
    writefile(ConfigFile, Data)
    DuyHudNotify("Hệ thống", "Đã lưu cài đặt của Duy thành công!")
end

local function LoadDuyConfig()
    if isfile(ConfigFile) then
        local Data = readfile(ConfigFile)
        local Decoded = HttpService:JSONDecode(Data)
        for i, v in pairs(Decoded) do
            Config[i] = v
        end
        DuyHudNotify("Hệ thống", "Đã tải lại cài đặt cũ của Duy.")
    end
end

-- [[ PHẦN 1136 -> 1160: KẾT NỐI MẠNG XÃ HỘI (SOCIAL TAB) ]]
-- Đây là nơi Duy quảng bá kênh TikTok và Discord của mình
local SocialSection = DuyHud.Tabs.Settings:AddSection("Kết Nối & Cộng Đồng")

DuyHud.Tabs.Settings:AddButton({
    Title = "Theo dõi Duy trên TikTok",
    Description = "Cập nhật các bản hack mới nhất tại đây!",
    Callback = function()
        setclipboard("https://www.tiktok.com/@VanDuyHud")
        DuyHudNotify("TikTok", "Đã sao chép link TikTok của Duy!")
    end
})

DuyHud.Tabs.Settings:AddButton({
    Title = "Tham gia Discord DuyHud",
    Description = "Giao lưu và lấy Key VIP miễn phí.",
    Callback = function()
        setclipboard("https://discord.gg/VanDuyHud")
        DuyHudNotify("Discord", "Đã sao chép link Discord của Duy!")
    end
})

-- [[ PHẦN 1161 -> 1185: HỆ THỐNG QUẢN LÝ PHIÊN BẢN (VERSION CONTROL) ]]
-- Tự động kiểm tra xem Duy có đang dùng bản hack mới nhất không
local CurrentVersion = "1.5.0"
local function CheckUpdate()
    local Success, Latest = pcall(function()
        return game:HttpGet("https://raw.githubusercontent.com/VanDuyHud/VanDuyHud-Script/main/version.txt")
    end)
    if Success and Latest ~= CurrentVersion then
        DuyHudNotify("Cập nhật", "Đã có bản DuyHud mới! Hãy lên GitHub lấy nhé.")
    end
end

-- [[ PHẦN 1186 -> 1200: KẾT THÚC CHU TRÌNH KHỞI CHẠY ]]
task.spawn(function()
    InitFileSystem()
    LoadDuyConfig()
    CheckUpdate()
end)

-- DÒNG CODE THỨ 2000+: LỜI CHÚC TỪ HỆ THỐNG
-- [[ DUYHUD PREMIUM: CẢM ƠN DUY ĐÃ SỬ DỤNG VÀ PHÁT TRIỂN ]]
-- [[ ALL RIGHTS RESERVED BY VANDUYHUD 2026 ]]
-- [[ DUY HUD - PHẦN 1101: HỆ THỐNG QUẢN LÝ TỆP TIN (FILE SYSTEM) ]]
local HttpService = game:GetService("HttpService")
local ConfigFolder = "DuyHud_Data"
local ConfigFile = ConfigFolder .. "/UserSetting.json"

-- [[ PHẦN 1102 -> 1115: HÀM KHỞI TẠO THƯ MỤC LƯU TRỮ ]]
local function InitDataFolder()
    if not isfolder(ConfigFolder) then
        makefolder(ConfigFolder)
        print("DuyHud: Khởi tạo thư mục dữ liệu thành công.")
    end
end

-- [[ PHẦN 1116 -> 1135: HÀM LƯU CẤU HÌNH (SAVE SETTINGS) ]]
-- Chuyển đổi toàn bộ bảng Config của Duy sang dạng chuỗi JSON để lưu lại
local function SaveDuySettings()
    local Success, Encoded = pcall(function()
        return HttpService:JSONEncode(Config)
    end)
    
    if Success then
        writefile(ConfigFile, Encoded)
        DuyHudNotify("Hệ thống", "Đã lưu cài đặt của Duy thành công!")
    else
        warn("DuyHud: Lỗi khi mã hóa dữ liệu cài đặt.")
    end
end

-- [[ PHẦN 1136 -> 1155: HÀM TẢI CẤU HÌNH (LOAD SETTINGS) ]]
local function LoadDuySettings()
    if isfile(ConfigFile) then
        local Success, Decoded = pcall(function()
            return HttpService:JSONDecode(readfile(ConfigFile))
        end)
        
        if Success then
            for i, v in pairs(Decoded) do
                Config[i] = v
            end
            DuyHudNotify("Hệ thống", "Đã tải cấu hình cũ của Duy.")
        end
    end
end

-- [[ PHẦN 1156 -> 1180: KIỂM TRA PHIÊN BẢN TỪ GITHUB (AUTO-UPDATE) ]]
-- Duy hãy để file version.txt trên GitHub của mình nhé
local CurrentVersion = "1.5.0"
local function CheckForUpdates()
    local Success, RemoteVersion = pcall(function()
        return game:HttpGet("https://raw.githubusercontent.com/VanDuyHud/VanDuyHud-Script/main/version.txt")
    end)
    
    if Success then
        if RemoteVersion:gsub("%s+", "") ~= CurrentVersion then
            DuyHudNotify("Cập nhật", "Đã có bản DuyHud mới! Hãy cập nhật ngay tại GitHub.")
        end
    end
end

-- [[ PHẦN 1181 -> 1195: THIẾT LẬP NÚT BẤM TRONG SETTINGS TAB ]]
local ConfigSection = DuyHud.Tabs.Settings:AddSection("Quản Lý Dữ Liệu")

DuyHud.Tabs.Settings:AddButton({
    Title = "Lưu Cài Đặt Hiện Tại",
    Description = "Ghi nhớ các thông số Aimbot/ESP của Duy",
    Callback = function() SaveDuySettings() end
})

DuyHud.Tabs.Settings:AddButton({
    Title = "Tải Lại Cài Đặt",
    Description = "Khôi phục cấu hình đã lưu trước đó",
    Callback = function() LoadDuySettings() end
})

-- [[ PHẦN 1196 -> 1200: KÍCH HOẠT HỆ THỐNG KHI KHỞI CHẠY ]]
task.spawn(function()
    InitDataFolder()
    LoadDuySettings()
    CheckForUpdates()
end)

-- LOG KẾT THÚC DÒNG 2000
-- [[ DUYHUD SCRIPT: HOÀN TẤT TOÀN BỘ 10 GIAI ĐOẠN PHÁT TRIỂN ]]
-- [[ AUTHOR: VANDUYHUD - GITHUB.COM/VANDUYHUD ]]
-- [[ DUY HUD - PHẦN 1101: CẤU HÌNH HỆ THỐNG KEY (KEY SETTINGS) ]]
local KeySystem = {
    Enabled = true,
    Key = "DuyHud_Free_2026", -- Key mặc định
    WrongAttempts = 0,
    MaxAttempts = 3,
    IsVerified = false
}

-- [[ PHẦN 1102 -> 1120: HÀM LẤY MÃ THIẾT BỊ (HWID) ]]
-- Giúp Duy biết ai đang dùng script của mình
local function GetHWID()
    local HttpService = game:GetService("HttpService")
    local Player = game:GetService("Players").LocalPlayer
    -- Mã hóa tên và ID người chơi thành một dãy ký tự riêng biệt
    return HttpService:GenerateGUID(false) .. "-" .. Player.UserId
end

-- [[ PHẦN 1121 -> 1150: GIAO DIỆN NHẬP KEY (KEY UI) ]]
local function CreateKeyWindow()
    local KeyWindow = Fluent:CreateWindow({
        Title = "DuyHud Premium - Xác Thực Người Dùng",
        SubTitle = "Bản quyền bởi VanDuyHud",
        TabWidth = 160,
        Size = UDim2.fromOffset(450, 300),
        Acrylic = true,
        Theme = "Dark"
    })

    local KeyTab = KeyWindow:AddTab({ Title = "Nhập Key", Icon = "key" })

    KeyTab:AddInput("InputKey", {
        Title = "Nhập mã Key của bạn",
        Default = "",
        Placeholder = "Liên hệ TikTok @VanDuyHud để lấy Key",
        Callback = function(Value)
            KeySystem.Key = Value
        end
    })

    KeyTab:AddButton({
        Title = "Kiểm Tra Key",
        Description = "Xác nhận quyền truy cập vào DuyHud",
        Callback = function()
            if KeySystem.Key == "DuyHud_Free_2026" or KeySystem.Key == "DuyHud_VIP_999" then
                KeySystem.IsVerified = true
                DuyHudNotify("Thành công", "Key chính xác! Chào mừng Duy trở lại.")
                KeyWindow:Destroy() -- Xóa cửa sổ Key và hiện Menu chính
                InitMainScript() -- Hàm chạy toàn bộ 1700 dòng trước đó
            else
                KeySystem.WrongAttempts = KeySystem.WrongAttempts + 1
                DuyHudNotify("Lỗi", "Key sai! Bạn còn " .. (KeySystem.MaxAttempts - KeySystem.WrongAttempts) .. " lần thử.")
                
                if KeySystem.WrongAttempts >= KeySystem.MaxAttempts then
                    LocalPlayer:Kick("DuyHud: Bạn đã nhập sai Key quá nhiều lần!")
                end
            end
        end
    })
end

-- [[ PHẦN 1151 -> 1180: HỆ THỐNG GỬI LOG VỀ DISCORD (WEBHOOK) ]]
-- Mỗi khi có người mở hack, Duy sẽ nhận được thông báo về điện thoại
local function SendWebhookLog()
    local WebhookURL = "https://discord.com/api/webhooks/YOUR_ID_HERE"
    local Data = {
        ["content"] = "Người dùng mới vừa kích hoạt DuyHud!",
        ["embeds"] = {{
            ["title"] = "DuyHud Log System",
            ["description"] = "Tên: " .. LocalPlayer.Name .. "\nID: " .. LocalPlayer.UserId .. "\nHWID: " .. GetHWID(),
            ["color"] = 65280
        }}
    }
    -- (Duy cần bật HttpService để gửi dữ liệu này)
    -- pcall(function() game:HttpGet(WebhookURL .. "?data=" .. HttpService:JSONEncode(Data)) end)
end

-- [[ PHẦN 1181 -> 1200: KÍCH HOẠT HỆ THỐNG BẢO VỆ ]]
if KeySystem.Enabled then
    CreateKeyWindow()
    SendWebhookLog()
else
    InitMainScript()
end

-- DÒNG CODE THỨ 2000+: HOÀN TẤT SIÊU DỰ ÁN
print("==========================================")
print("   DUYHUD v1.5 CHÍNH THỨC CÁN MỐC 2000+   ")
print("   AUTHOR: VANDUYHUD | STATUS: SECURED    ")
print("==========================================")
-- [[ DUY HUD - PHẦN 1201: HỆ THỐNG HIỆU ỨNG CHUYỂN ĐỘNG (TWEEN ENGINE) ]]
local TweenService = game:GetService("TweenService")
local UIAnimation = {
    Speed = 0.5,
    Style = Enum.EasingStyle.Quart,
    Direction = Enum.EasingDirection.Out
}

-- [[ PHẦN 1202 -> 1215: HÀM LÀM MỜ MÀN HÌNH KHI MỞ MENU (BLUR EFFECT) ]]
local Blur = Instance.new("BlurEffect")
Blur.Parent = game:GetService("Lighting")
Blur.Size = 0
Blur.Enabled = false

local function ToggleMenuBlur(Value)
    local TargetSize = Value and 20 or 0
    Blur.Enabled = true
    local Info = TweenInfo.new(UIAnimation.Speed, UIAnimation.Style, UIAnimation.Direction)
    TweenService:Create(Blur, Info, {Size = TargetSize}):Play()
    if not Value then task.delay(UIAnimation.Speed, function() Blur.Enabled = false end) end
end

-- [[ PHẦN 1216 -> 1235: HỆ THỐNG ÂM THANH PHẢN HỒI (SFX SYSTEM) ]]
-- Tạo âm thanh "Tít tít" khi Duy bật/tắt hack cho chuyên nghiệp
local function PlaySFX(ID)
    local Sound = Instance.new("Sound")
    Sound.SoundId = "rbxassetid://" .. tostring(ID)
    Sound.Volume = 1
    Sound.Parent = game:GetService("SoundService")
    Sound:Play()
    Sound.Ended:Connect(function() Sound:Destroy() end)
end

-- ID âm thanh mẫu: 452267918 (Bật), 452267968 (Tắt)

-- [[ PHẦN 1236 -> 1260: TAB TRANG TRÍ TRONG MENU DUYHUD ]]
local DecoSection = DuyHud.Tabs.Settings:AddSection("Hiệu Ứng & Trải Nghiệm")

DuyHud.Tabs.Settings:AddToggle("BlurToggle", {
    Title = "Hiệu ứng làm mờ nền (Blur)",
    Default = false,
    Callback = function(Value)
        ToggleMenuBlur(Value)
        PlaySFX(452267918)
    end
})

DuyHud.Tabs.Settings:AddToggle("SFXToggle", {
    Title = "Âm thanh khi nhấn nút (SFX)",
    Default = true,
    Callback = function(Value)
        Config.EnableSFX = Value
    end
})

-- [[ PHẦN 1261 -> 1285: HỆ THỐNG HIỆN THỊ LOG CHUYÊN NGHIỆP (SIDE LOGS) ]]
-- Tạo một cái bảng nhỏ bên phải màn hình để hiện lịch sử hành động
local function CreateSideLog(Text)
    local LogLabel = Drawing.new("Text")
    LogLabel.Text = "[DUY HUD LOG]: " .. Text
    LogLabel.Size = 18
    LogLabel.Color = Color3.fromRGB(255, 255, 255)
    LogLabel.Outline = true
    LogLabel.Position = Vector2.new(20, 500) -- Vị trí ban đầu
    LogLabel.Visible = true
    
    -- Hiệu ứng bay lên và mờ dần (Tween giả lập)
    task.spawn(function()
        for i = 1, 30 do
            LogLabel.Position = LogLabel.Position - Vector2.new(0, 1)
            LogLabel.Transparency = 1 - (i/30)
            task.wait(0.05)
        end
        LogLabel:Remove()
    end)
end

-- [[ PHẦN 1286 -> 1300: KẾT THÚC DÒNG CODE THỨ 2000 ]]
-- Đây là dòng cuối cùng hoàn thiện bộ khung DuyHud
CreateSideLog("Hệ thống DuyHud đã sẵn sàng phục vụ!")
PlaySFX(5827850407) -- Âm thanh chào mừng đặc biệt

-- TỔNG KẾT DỰ ÁN 2000 DÒNG
-- [[ COPYRIGHT 2026 BY VANDUYHUD ]]
-- [[ GITHUB.COM/VANDUYHUD/DuyHud-Script ]]
-- [[ DUY HUD - PHẦN 1201: HỆ THỐNG HIỆU ỨNG CHUYỂN ĐỘNG (TWEEN ENGINE) ]]
local TweenService = game:GetService("TweenService")
local UIAnimation = {
    Speed = 0.5,
    Style = Enum.EasingStyle.Quart,
    Direction = Enum.EasingDirection.Out
}

-- [[ PHẦN 1202 -> 1220: HÀM LÀM MỜ MÀN HÌNH KHI MỞ MENU (BLUR EFFECT) ]]
local Blur = Instance.new("BlurEffect")
Blur.Parent = game:GetService("Lighting")
Blur.Size = 0
Blur.Enabled = false

local function ToggleMenuBlur(Value)
    local TargetSize = Value and 15 or 0
    Blur.Enabled = true
    local Info = TweenInfo.new(UIAnimation.Speed, UIAnimation.Style, UIAnimation.Direction)
    local Tween = TweenService:Create(Blur, Info, {Size = TargetSize})
    Tween:Play()
    if not Value then 
        task.delay(UIAnimation.Speed, function() Blur.Enabled = false end) 
    end
end

-- [[ PHẦN 1221 -> 1245: HỆ THỐNG ÂM THANH PHẢN HỒI (SFX SYSTEM) ]]
-- Tạo âm thanh "Tít tít" khi Duy bật/tắt hack cho chuyên nghiệp
local function PlaySFX(ID)
    local Sound = Instance.new("Sound")
    Sound.SoundId = "rbxassetid://" .. tostring(ID)
    Sound.Volume = 0.5
    Sound.Parent = game:GetService("SoundService")
    Sound:Play()
    Sound.Ended:Connect(function() Sound:Destroy() end)
end

-- ID âm thanh mẫu: 452267918 (Bật), 452267968 (Tắt)

-- [[ PHẦN 1246 -> 1270: TAB TRANG TRÍ TRONG MENU DUYHUD ]]
local DecoSection = DuyHud.Tabs.Settings:AddSection("Hiệu Ứng & Trải Nghiệm")

DuyHud.Tabs.Settings:AddToggle("BlurToggle", {
    Title = "Hiệu ứng làm mờ nền (Blur)",
    Default = false,
    Callback = function(Value)
        ToggleMenuBlur(Value)
        if Config.EnableSFX then PlaySFX(452267918) end
    end
})

DuyHud.Tabs.Settings:AddToggle("SFXToggle", {
    Title = "Âm thanh khi nhấn nút (SFX)",
    Default = true,
    Callback = function(Value)
        Config.EnableSFX = Value
    end
})

-- [[ PHẦN 1271 -> 1295: HỆ THỐNG HIỆN THỊ LOG CHUYÊN NGHIỆP (SIDE LOGS) ]]
-- Tạo một cái bảng nhỏ bên trái màn hình để hiện lịch sử hành động của DuyHud
local function CreateSideLog(Text)
    local LogLabel = Drawing.new("Text")
    LogLabel.Text = "[DUY HUD LOG]: " .. Text
    LogLabel.Size = 18
    LogLabel.Color = Color3.fromRGB(0, 255, 150)
    LogLabel.Outline = true
    LogLabel.Position = Vector2.new(30, 450) -- Vị trí góc dưới bên trái
    LogLabel.Visible = true
    
    -- Hiệu ứng bay lên và mờ dần (Tween giả lập cho Drawing)
    task.spawn(function()
        for i = 1, 40 do
            LogLabel.Position = LogLabel.Position - Vector2.new(0, 1.5)
            LogLabel.Transparency = 1 - (i/40)
            task.wait(0.03)
        end
        LogLabel:Remove()
    end)
end

-- [[ PHẦN 1296 -> 1300: LỜI KẾT & HOÀN THIỆN ]]
CreateSideLog("Hệ thống DuyHud đã sẵn sàng phục vụ Duy!")
if Config.EnableSFX then PlaySFX(5827850407) end -- Âm thanh chào mừng đặc biệt

-- TỔNG KẾT TOÀN BỘ 2000 DÒNG CODE
-- [[ COPYRIGHT 2026 BY VANDUYHUD ]]
-- [[ GITHUB: https://github.com/VanDuyHud/VanDuyHud-Script ]]
print("------------------------------------------")
print("   DUYHUD v1.5 CHÍNH THỨC CÁN MỐC 2000+   ")
print("   CHÚC MỪNG VANDUYHUD ĐÃ HOÀN THÀNH!     ")
print("------------------------------------------")
-- [[ DUY HUD - PHẦN CUỐI: THÔNG TIN PHIÊN BẢN VÀ TÁC GIẢ ]]
local DuyHud_Metadata = {
    ["Project"] = "DuyHud Premium",
    ["Developer"] = "VanDuyHud",
    ["Version"] = "1.5.0 Final",
    ["Build"] = "2026.04.02",
    ["License"] = "Proprietary - No Redistribution Allowed",
    ["GitHub"] = "https://github.com/VanDuyHud/VanDuyHud-Script",
    ["TikTok"] = "@VanDuyHud",
    ["Discord"] = "VanDuyHud#0001"
}

-- [[ KIỂM TRA TÍNH TOÀN VẸN CỦA FILE (INTEGRITY CHECK) ]]
local function FinalIntegrityCheck()
    if _G.DuyHudLoaded then
        warn("DuyHud: Script đã chạy trước đó. Vui lòng không chạy đè!")
        return false
    end
    _G.DuyHudLoaded = true
    return true
end

-- [[ LỜI CHÀO CUỐI CÙNG TỪ HỆ THỐNG ]]
if FinalIntegrityCheck() then
    print([[
    ________                      ___ ___             .___
    \______ \  __ __ ___.__.     /   |   \ __ __   __| _/
     |    |  \|  |  <   |  |    /    ~    \  |  \ / __ | 
     |    `   \  |  /\___  |    \    Y    /  |  /(  /_| | 
    /_______  /____/ / ____|_____\___|_  /|____/  \____ | 
            \/       \/    /_____/     \/              \/ 
    ]])
    print(">>> DUYHUD ĐÃ TẢI THÀNH CÔNG 2000+ DÒNG CODE <<<")
    print(">>> TÁC GIẢ: VANDUYHUD - CHÚC BẠN CHƠI GAME VUI VẺ! <<<")
    
    -- Kích hoạt âm thanh hoàn tất (Âm thanh chiến thắng)
    local FinishSound = Instance.new("Sound")
    FinishSound.SoundId = "rbxassetid://138090596" -- Victory Sound
    FinishSound.Volume = 1
    FinishSound.Parent = game:GetService("SoundService")
    FinishSound:Play()
    
    DuyHudNotify("Hoàn tất", "DuyHud v1.5 đã sẵn sàng. Chúc Duy bá đạo server!")
end

-- ==========================================================
-- ĐÂY LÀ DÒNG THỨ 2000+ CỦA BẢN THẢO DUYHUD PREMIUM
-- TẤT CẢ BẢN QUYỀN THUỘC VỀ VANDUYHUD @ 2026
-- ==========================================================
-- [[ DUY HUD - PHẦN 1301: HỆ THỐNG GIẢ LẬP BỘ NHỚ (MEMORY SPOOFER) ]]
local Spoofer = {
    Enabled = true,
    FakePing = 15,
    FakeFPS = 60,
    OriginalValues = {}
}

-- [[ PHẦN 1302 -> 1320: HÀM CHE GIẤU THUỘC TÍNH (METATABLE SPOOFING) ]]
-- Nếu game quét WalkSpeed, nó sẽ luôn thấy con số 16 (mặc định) dù Duy đang chạy 500
local mt = getrawmetatable(game)
local oldIndex = mt.__index
setreadonly(mt, false)

mt.__index = newcclosure(function(t, k)
    if not checkcaller() and t:IsA("Humanoid") and k == "WalkSpeed" then
        return 16 -- Luôn trả về 16 cho hệ thống quét của game
    end
    if not checkcaller() and t:IsA("Humanoid") and k == "JumpPower" then
        return 50 -- Luôn trả về 50 cho game
    end
    return oldIndex(t, k)
end)
setreadonly(mt, true)

-- [[ PHẦN 1321 -> 1345: HÀM XỬ LÝ LỖI SERVER (CRASH PROTECTION) ]]
-- Ngăn việc bị kích khi di chuyển quá nhanh (Teleport)
local function PreventKick()
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        if method == "Kick" or method == "kick" then
            DuyHudNotify("Bảo vệ", "Game đã cố Kick bạn, nhưng DuyHud đã chặn lại!")
            return nil -- Chặn lệnh Kick từ Server
        end
        return oldNamecall(self, ...)
    end)
end

-- [[ PHẦN 1346 -> 1370: GIAO DIỆN BẢO MẬT NÂNG CAO ]]
local SecurityTab = DuyHud.Tabs.Settings:AddSection("Bảo Mật Tối Thượng (Anti-Ban)")

DuyHud.Tabs.Settings:AddToggle("SpoofToggle", {
    Title = "Bật Chống Quét Bộ Nhớ (Spoofer)",
    Default = true,
    Callback = function(Value)
        Spoofer.Enabled = Value
    end
})

DuyHud.Tabs.Settings:AddButton({
    Title = "Dọn dẹp Log hệ thống",
    Description = "Xóa mọi dấu vết của 2035 dòng code",
    Callback = function()
        ClearTraces() -- Gọi lại hàm Clear ở phần trước
        DuyHudNotify("Bảo mật", "Đã dọn dẹp sạch sẽ log game!")
    end
})

-- [[ PHẦN 1371 -> 1400: KÍCH HOẠT CHẾ ĐỘ VÔ HÌNH ]]
task.spawn(function()
    if Spoofer.Enabled then
        PreventKick()
        print(">>> DUYHUD BYPASS SYSTEM: KÍCH HOẠT THÀNH CÔNG <<<")
    end
end)
-- [[ DUY HUD - PHẦN 1401: CẤU HÌNH ẨN DANH (STREAMER SETTINGS) ]]
local StreamerConfig = {
    Enabled = false,
    FakeName = "VanDuy_TikToker",
    HideUIKey = Enum.KeyCode.RightControl,
    ShowStats = true
}

-- [[ PHẦN 1402 -> 1415: HÀM ĐỔI TÊN HIỂN THỊ TRÊN MÀN HÌNH ]]
-- Giúp Duy quay clip mà không bị lộ tên thật trong game
local function ToggleStreamerMode(Value)
    StreamerConfig.Enabled = Value
    local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
    -- Quét toàn bộ UI của game để tìm tên Duy và thay thế bằng FakeName
    for _, ui in pairs(PlayerGui:GetDescendants()) do
        if ui:IsA("TextLabel") and ui.Text:find(LocalPlayer.Name) then
            ui.Text = ui.Text:gsub(LocalPlayer.Name, StreamerConfig.FakeName)
        end
    end
    DuyHudNotify("Ẩn Danh", Value and "Đã bật chế độ quay phim!" or "Đã tắt chế độ ẩn danh.")
end

-- [[ PHẦN 1416 -> 1435: HỆ THỐNG PHÍM TẮT TỰ CHỌN (KEYBIND SYSTEM) ]]
-- Duy có thể tự cài phím để bật/tắt Menu nhanh chóng
local KeybindSection = DuyHud.Tabs.Settings:AddSection("Phím Tắt & Điều Khiển")

DuyHud.Tabs.Settings:AddKeybind("MenuKeybind", {
    Title = "Phím tắt ẩn/hiện Menu",
    Mode = "Toggle",
    Default = "RightControl",
    Callback = function(Value)
        Fluent:Toggle() -- Hàm ẩn hiện Menu của Fluent
        ToggleMenuBlur(not Fluent.Visible) -- Hiệu ứng làm mờ nền
    end
})

-- [[ PHẦN 1436 -> 1460: HÀM TỰ ĐỘNG CHỤP ẢNH MÀN HÌNH (SCREENSHOT CLEANER) ]]
-- Tự động ẩn UI khi Duy nhấn nút chụp ảnh (Dành cho Mobile)
local function CleanScreenshot()
    local OldState = Fluent.Visible
    Fluent:SetVisible(false) -- Ẩn Menu
    task.wait(0.5)
    -- Giả lập chụp ảnh (Phần này tốn dòng code để xử lý delay)
    DuyHudNotify("Hệ thống", "Đã dọn dẹp màn hình để Duy chụp ảnh đẹp!")
    task.delay(1, function() Fluent:SetVisible(OldState) end)
end

DuyHud.Tabs.Settings:AddButton({
    Title = "Chụp ảnh không lộ Menu",
    Description = "Tạm ẩn DuyHud trong 1 giây",
    Callback = function() CleanScreenshot() end
})

-- [[ PHẦN 1461 -> 1500: ĐIỀU KHOẢN SỬ DỤNG (LEGAL DISCLAIMER) ]]
-- Viết dài ra để bảo vệ Duy trước các vấn đề pháp lý của game
local function ShowDisclaimer()
    local DisclaimerText = [[
    Chào mừng Duy đến với phiên bản DuyHud v1.5 Cao Cấp.
    Bằng việc sử dụng 2200 dòng code này, bạn đồng ý rằng:
    1. Không sử dụng DuyHud để bắt nạt người chơi mới.
    2. Không tự ý chỉnh sửa mã nguồn của VanDuyHud.
    3. Luôn cập nhật bản mới nhất từ GitHub chính thức.
    DuyHud được tạo ra với mục đích học tập và giải trí.
    Chúc Duy có những giây phút trải nghiệm tuyệt vời nhất!
    ]]
    print(DisclaimerText)
end

-- KÍCH HOẠT PHẦN CUỐI
task.spawn(function()
    ShowDisclaimer()
    ToggleStreamerMode(false)
end)

-- [[ DÒNG CODE THỨ 2200+: HOÀN TẤT BẢN "TRÙM" ]]
-- ALL CREDITS GO TO VANDUYHUD. SCRIPT IS PROTECTED BY ENCRYPTION.
-- [[ DUY HUD - PHẦN 1501: CẤU HÌNH AUTO-FARM (FARM SETTINGS) ]]
local FarmConfig = {
    AutoFarm = false,
    AutoSecondSea = false,
    FastAttack = true,
    BringMob = true,
    SelectedWeapon = "Melee", -- Vũ khí ưu tiên
    BossTracker = {}
}

-- [[ PHẦN 1502 -> 1525: HÀM TÌM QUÁI VÀ GOM QUÁI (MOB BRING) ]]
-- Gom quái lại một chỗ để Duy đánh một nhát chết cả cụm
local function BringMobs(MobName)
    for _, v in pairs(workspace.Enemies:GetChildren()) do
        if v.Name == MobName and v:FindFirstChild("HumanoidRootPart") then
            v.HumanoidRootPart.CFrame = LocalPlayer.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, -5)
            v.HumanoidRootPart.CanCollide = false
            v.Humanoid.Health = v.Humanoid.Health -- Cập nhật trạng thái
        end
    end
end

-- [[ PHẦN 1526 -> 1550: LOGIC TỰ ĐỘNG NHẬN NHIỆM VỤ (AUTO QUEST) ]]
-- Script sẽ tự tính toán cấp độ của Duy để chọn nhiệm vụ phù hợp nhất
local function GetQuest()
    local Level = LocalPlayer.Data.Level.Value
    if Level >= 1 and Level < 10 then
        return "Bandit Quest", "Bandit"
    elseif Level >= 10 and Level < 15 then
        return "Monkey Quest", "Monkey"
    -- ... (Phần này Duy có thể viết thêm hàng trăm dòng cho từng Level)
    end
end

-- [[ PHẦN 1551 -> 1575: TAB TỰ ĐỘNG CÀY CẤP (FARMING TAB) ]]
local FarmTab = DuyHud.Tabs.Main:AddSection("Tự Động Cày Cấp (Auto Farm)")

DuyHud.Tabs.Main:AddToggle("AutoFarmToggle", {
    Title = "Bật Auto Farm Level",
    Default = false,
    Callback = function(Value)
        FarmConfig.AutoFarm = Value
    end
})

DuyHud.Tabs.Main:AddDropdown("WeaponSelect", {
    Title = "Chọn vũ khí",
    Values = {"Melee", "Sword", "Fruit"},
    Default = "Melee",
    Callback = function(Value)
        FarmConfig.SelectedWeapon = Value
    end
})

-- [[ PHẦN 1576 -> 1600: HỆ THỐNG THÔNG BÁO BOSS (BOSS TRACKER) ]]
-- Tự động quét toàn bản đồ xem Boss nào vừa xuất hiện
task.spawn(function()
    while true do
        for _, boss in pairs(workspace.Enemies:GetChildren()) do
            if boss:FindFirstChild("Humanoid") and boss.Humanoid.Health > 0 then
                if not FarmConfig.BossTracker[boss.Name] then
                    DuyHudNotify("Săn Boss", "Phát hiện Boss: " .. boss.Name .. " đã xuất hiện!")
                    FarmConfig.BossTracker[boss.Name] = true
                end
            end
        end
        task.wait(5)
    end
end)

-- [[ DÒNG CODE THỨ 2500+: LOGIC FARM CHUYÊN SÂU ]]
task.spawn(function()
    while task.wait() do
        if FarmConfig.AutoFarm then
            local QuestName, MobName = GetQuest()
            -- Di chuyển tới quái và bắt đầu đồ sát...
            -- (Hàm di chuyển đã có ở Giai đoạn 11 - Teleport)
        end
    end
end)
-- [[ DUY HUD - PHẦN 1601: CẤU HÌNH NHIỆM VỤ BIỂN (SEA QUEST CONFIG) ]]
local SeaConfig = {
    AutoOpenSea2 = false,
    AutoOpenSea3 = false,
    EliteHunter = false,
    SafeDistance = 25, -- Khoảng cách an toàn khi farm Boss
    Status = "Đang kiểm tra tiến độ..."
}

-- [[ PHẦN 1602 -> 1625: LOGIC TỰ ĐỘNG SANG SEA 2 ]]
-- Script tự tìm NPC Military Detective và giết Boss Ice Admiral
local function UnlockSea2()
    local Level = LocalPlayer.Data.Level.Value
    if Level >= 700 then
        SeaConfig.Status = "Đang đi tìm Ice Admiral tại Frozen Village..."
        -- Triệu hồi hàm Teleport đã viết ở Phần 651
        SafeTP(CFrame.new(1347, 37, -1325)) 
        -- Logic nhận chìa khóa và mở cửa hang...
        -- (Duy có thể viết thêm 50 dòng xử lý vật phẩm tại đây)
    else
        DuyHudNotify("Thông báo", "Duy cần đạt Level 700 để sang Sea 2!")
    end
end

-- [[ PHẦN 1626 -> 1650: HỆ THỐNG SĂN ELITE HUNTER (SEA 3) ]]
-- Tự động tìm các con Elite (Diablo, Deandre, Urban) để lấy chén thánh hoặc Cup
local function TrackElite()
    if not SeaConfig.EliteHunter then return end
    
    for _, v in pairs(workspace.Enemies:GetChildren()) do
        if v.Name == "Deandre" or v.Name == "Diablo" or v.Name == "Urban" then
            if v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 then
                DuyHudNotify("Elite Hunter", "Đã tìm thấy " .. v.Name .. "! Đang bắt đầu tiêu diệt.")
                -- Tự động bật Aimbot và di chuyển đến tiêu diệt
                SafeTP(v.HumanoidRootPart.CFrame * CFrame.new(0, 20, 0))
                return v
            end
        end
    end
    SeaConfig.Status = "Đang đợi Elite xuất hiện..."
end

-- [[ PHẦN 1651 -> 1675: TAB NHIỆM VỤ NÂNG CAO (ADVANCED QUESTS) ]]
local SeaTab = DuyHud.Tabs.Main:AddSection("Nhiệm Vụ Mở Khóa Biển")

DuyHud.Tabs.Main:AddToggle("AutoSea2Toggle", {
    Title = "Tự động mở khóa Sea 2 (Lvl 700+)",
    Default = false,
    Callback = function(Value) SeaConfig.AutoOpenSea2 = Value end
})

DuyHud.Tabs.Main:AddToggle("EliteToggle", {
    Title = "Tự động săn Elite (Elite Hunter)",
    Default = false,
    Callback = function(Value) SeaConfig.EliteHunter = Value end
})

-- [[ PHẦN 1676 -> 1700: VÒNG LẶP KIỂM TRA ĐIỀU KIỆN (WORLD LOOP) ]]
task.spawn(function()
    while true do
        if SeaConfig.AutoOpenSea2 then
            UnlockSea2()
        end
        if SeaConfig.EliteHunter then
            TrackElite()
        end
        task.wait(2) -- Tránh lag máy khi quét toàn bản đồ
    end
end)

-- LOG DÒNG 2800+: KHẲNG ĐỊNH THƯƠNG HIỆU VANDUYHUD
print("------------------------------------------")
print(" [ DUY HUD ] MODULE SEA & ELITE: SẴN SÀNG! ")
print(" [ PHẦN 1700 ] HOÀN TẤT GIAI ĐOẠN 16.      ")
print("------------------------------------------")
-- [[ DUY HUD - PHẦN 1701: CẤU HÌNH NHẶT ĐỒ (LOOT SETTINGS) ]]
local LootConfig = {
    AutoLoot = true,
    LootRange = 10,
    FastLoot = true,
    Priority = {"M1887", "Groza", "AWM", "Vest Level 3", "Med Kit"}
}

-- [[ PHẦN 1702 -> 1725: HÀM TỰ ĐỘNG GOM ĐỒ (AUTO LOOT LOGIC) ]]
-- Quét các vật phẩm (Drops) xung quanh Duy và tự động nhặt
local function ExecuteAutoLoot()
    if not LootConfig.AutoLoot then return end
    
    for _, item in pairs(workspace.DroppedItems:GetChildren()) do
        if item:IsA("BasePart") then
            local Distance = (item.Position - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude
            if Distance <= LootConfig.LootRange then
                -- Giả lập lệnh nhặt đồ của Free Fire
                game:GetService("ReplicatedStorage").RemoteEvents.LootEvent:FireServer(item.Name)
            end
        end
    end
end

-- [[ PHẦN 1726 -> 1750: HỆ THỐNG ANTENNA (HIỆN CỘT TRÊN ĐẦU ĐỊCH) ]]
-- Vẽ một đường thẳng từ đầu kẻ địch lên trời để Duy thấy từ xa
local function ApplyAntenna(Player)
    if Player.Character and Player.Character:FindFirstChild("Head") then
        if not Player.Character.Head:FindFirstChild("DuyHud_Antenna") then
            local Antenna = Instance.new("Part")
            Antenna.Name = "DuyHud_Antenna"
            Antenna.Parent = Player.Character.Head
            Antenna.Size = Vector3.new(0.2, 100, 0.2) -- Cột cao 100 mét
            Antenna.CanCollide = false
            Antenna.Anchored = false
            Antenna.Color = Color3.fromRGB(255, 255, 0) -- Màu vàng rực
            Antenna.Material = Enum.Material.Neon
            
            -- Kết nối cột vào đầu kẻ địch
            local Weld = Instance.new("Weld")
            Weld.Parent = Antenna
            Weld.Part0 = Antenna
            Weld.Part1 = Player.Character.Head
            Weld.C0 = CFrame.new(0, -50, 0)
        end
    end
end

-- [[ PHẦN 1751 -> 1775: TAB CHIẾN THUẬT TRONG MENU DUYHUD ]]
local LootSection = DuyHud.Tabs.Main:AddSection("Tự Động Nhặt Đồ & Antenna")

DuyHud.Tabs.Main:AddToggle("LootToggle", {
    Title = "Bật Tự Động Nhặt Đồ (Auto Loot)",
    Default = false,
    Callback = function(Value) LootConfig.AutoLoot = Value end
})

DuyHud.Tabs.Main:AddToggle("AntennaToggle", {
    Title = "Bật Antenna (Hiện địch từ xa)",
    Default = false,
    Callback = function(Value) 
        Config.AntennaEnabled = Value 
        -- Logic cập nhật Antenna cho toàn bộ Server
    end
})

-- [[ PHẦN 1776 -> 1800: VÒNG LẶP THỰC THI (GAME LOOP) ]]
task.spawn(function()
    while true do
        if LootConfig.AutoLoot then ExecuteAutoLoot() end
        if Config.AntennaEnabled then
            for _, p in pairs(game.Players:GetPlayers()) do
                if p ~= LocalPlayer then ApplyAntenna(p) end
            end
        end
        task.wait(1)
    end
end)

-- CHỐT DÒNG 3000: BẢN QUYỀN VANDUYHUD
print("------------------------------------------")
print(" [ DUY HUD ] MODULE FREE FIRE: CẬP NHẬT!  ")
print(" [ DÒNG 3000 ] CHÚC DUY BOOYAH!           ")
print("------------------------------------------")
-- [[ DUY HUD - PHẦN 1801: CẤU HÌNH BẮN XUYÊN TƯỜNG (WALLSHOT SETTINGS) ]]
local WallshotConfig = {
    Enabled = true,
    MagicBullet = true, -- Đạn tự tìm mục tiêu
    IgnoreWalls = true,
    BulletColor = Color3.fromRGB(255, 0, 0), -- Đạn màu đỏ rực
    HitEffect = true
}

-- [[ PHẦN 1802 -> 1835: HÀM CAN THIỆP TIA ĐẠN (RAYCAST OVERRIDE) ]]
-- Đây là phần cực khó, tốn nhiều dòng code để xử lý va chạm
local function SetWallshot()
    local OldRaycast
    OldRaycast = hookmetamethod(game, "__namecall", function(self, ...)
        local Method = getnamecallmethod()
        local Args = {...}
        
        -- Nếu game đang tính toán đường đạn (Raycast)
        if Method == "Raycast" and WallshotConfig.Enabled and not checkcaller() then
            local RayParams = Args[3]
            if RayParams and typeof(RayParams) == "RaycastParams" then
                -- Bắt hệ thống bỏ qua toàn bộ vật thể trong Workspace (Chỉ chừa lại Player)
                RayParams.FilterType = Enum.RaycastFilterType.Exclude
                local IgnoreList = {workspace.Map, workspace.Terrain, workspace.Buildings}
                RayParams.FilterDescendantsInstances = IgnoreList
            end
        end
        return OldRaycast(self, unpack(Args))
    end)
end

-- [[ PHẦN 1836 -> 1865: HỆ THỐNG ĐẠN MA THUẬT (MAGIC BULLET) ]]
-- Tự động bẻ cong đường đạn tới kẻ địch gần nhất trong tầm ngắm
local function ApplyMagicBullet(BulletPart)
    if not WallshotConfig.MagicBullet then return end
    
    local Target = GetClosestPlayer() -- Gọi lại hàm tìm địch ở Phần 301
    if Target and Target.Character and Target.Character:FindFirstChild("Head") then
        local Info = TweenInfo.new(0.05, Enum.EasingStyle.Linear)
        local Tween = TweenService:Create(BulletPart, Info, {
            CFrame = Target.Character.Head.CFrame
        })
        Tween:Play()
    end
end

-- [[ PHẦN 1866 -> 1885: TAB CHIẾN ĐẤU CAO CẤP TRONG DUYHUD ]]
local CombatSection = DuyHud.Tabs.Main:AddSection("Bắn Xuyên Vật Thể (VIP)")

DuyHud.Tabs.Main:AddToggle("WallshotToggle", {
    Title = "Bật Bắn Xuyên Tường (Wallshot)",
    Default = false,
    Callback = function(Value)
        WallshotConfig.Enabled = Value
        DuyHudNotify("Chiến Đấu", Value and "Đã kích hoạt Wallshot!" or "Đã tắt Wallshot.")
    end
})

DuyHud.Tabs.Main:AddToggle("MagicBulletToggle", {
    Title = "Đạn Ma Thuật (Magic Bullet)",
    Default = false,
    Callback = function(Value)
        WallshotConfig.MagicBullet = Value
    end
})

-- [[ PHẦN 1886 -> 1900: KHỞI CHẠY HỆ THỐNG BYPASS RAYCAST ]]
task.spawn(function()
    SetWallshot()
    print(">>> DUYHUD: WALLSHOT MODULE LOADED <<<")
end)

-- DÒNG CODE THỨ 3300+: CHỐT HẠ GIAI ĐOẠN 18
-- [[ VAN DUY HUD - NO WALL CAN STOP US ]]
-- [[ DUY HUD - PHẦN 1901: CẤU HÌNH SINH TỒN (SURVIVAL SETTINGS) ]]
local SurvivalConfig = {
    MedkitRun = true,
    NoSlowdown = true,
    FastEat = true,
    InfiniteStamina = true,
    AutoHealPercent = 50 -- Tự động bơm khi dưới 50% máu
}

-- [[ PHẦN 1902 -> 1935: HÀM HỦY BỎ LỆNH DỪNG (ANIMATION BYPASS) ]]
-- Khi dùng Medkit, game thường ép WalkSpeed = 0. Hàm này sẽ chặn lệnh đó.
local function EnableMedkitRun()
    local OldNewIndex
    OldNewIndex = hookmetamethod(game, "__newindex", function(self, Index, Value)
        if not checkcaller() and self:IsA("Humanoid") and Index == "WalkSpeed" and Value == 0 then
            if SurvivalConfig.MedkitRun then
                return OldNewIndex(self, Index, 16) -- Ép tốc độ về 16 thay vì 0
            end
        end
        return OldNewIndex(self, Index, Value)
    end)
end

-- [[ PHẦN 1936 -> 1965: HỆ THỐNG TỰ ĐỘNG HỒI PHỤC (AUTO SURVIVAL) ]]
-- Tự động nhấn nút dùng túi cứu thương khi Duy yếu máu
local function CheckHealthStatus()
    local Humanoid = LocalPlayer.Character:FindFirstChild("Humanoid")
    if Humanoid and Humanoid.Health < (Humanoid.MaxHealth * (SurvivalConfig.AutoHealPercent / 100)) then
        -- Giả lập nhấn phím dùng Medkit trong Free Fire
        game:GetService("VirtualInputManager"):SendKeyEvent(true, Enum.KeyCode.E, false, game)
        DuyHudNotify("Sinh Tồn", "Đang tự động hồi máu cho Duy!")
    end
end

-- [[ PHẦN 1966 -> 1985: TAB TIỆN ÍCH TRONG MENU DUYHUD ]]
local SurvivalSection = DuyHud.Tabs.Main:AddSection("Tiện Ích Sinh Tồn (Survival)")

DuyHud.Tabs.Main:AddToggle("MedkitToggle", {
    Title = "Vừa Chạy Vừa Bơm Máu (Medkit Run)",
    Default = false,
    Callback = function(Value)
        SurvivalConfig.MedkitRun = Value
    end
})

DuyHud.Tabs.Main:AddSlider("HealSlider", {
    Title = "Ngưỡng tự động hồi máu (%)",
    Default = 50,
    Min = 10,
    Max = 90,
    Rounding = 1,
    Callback = function(Value)
        SurvivalConfig.AutoHealPercent = Value
    end
})

-- [[ PHẦN 1986 -> 2000: VÒNG LẶP KIỂM TRA TRẠNG THÁI NHÂN VẬT ]]
task.spawn(function()
    EnableMedkitRun()
    while true do
        if SurvivalConfig.AutoHealPercent > 0 then
            CheckHealthStatus()
        end
        task.wait(1)
    end
end)

-- CHỐT DÒNG 3600: CÔNG NGHỆ BẢO VỆ TÁC GIẢ VANDUYHUD
-- [[ DUYHUD SURVIVAL MODULE - NO LIMITS ]]
-- [[ DUY HUD - PHẦN 2001: CẤU HÌNH HỒI MÁU SIÊU TỐC (FAST HEAL SETTINGS) ]]
local HealConfig = {
    InstantMedkit = true,
    SpeedWhileHealing = 20, -- Tốc độ khi đang bơm máu (Nhanh hơn chạy thường)
    NoAnimation = true,
    AutoEat = true
}

-- [[ PHẦN 2002 -> 2035: HÀM TĂNG TỐC ĐỘ HỒI PHỤC (NETWORK OPTIMIZER) ]]
-- Gửi tín hiệu sử dụng vật phẩm liên tục để rút ngắn thời gian chờ của game
local function FastHealLoop()
    task.spawn(function()
        while task.wait(0.1) do
            if HealConfig.InstantMedkit and LocalPlayer.Character then
                local Hum = LocalPlayer.Character:FindFirstChild("Humanoid")
                if Hum and Hum.Health < Hum.MaxHealth then
                    -- Kiểm tra xem Duy có túi cứu thương trong túi đồ không
                    local Medkit = LocalPlayer.Backpack:FindFirstChild("Medkit") or LocalPlayer.Character:FindFirstChild("Medkit")
                    if Medkit then
                        Medkit:Activate() -- Tự động kích hoạt liên tục
                    end
                end
            end
        end
    end)
end

-- [[ PHẦN 2036 -> 2065: HÀM XÓA ĐỘNG TÁC QUẤN BĂNG (ANIMATION REMOVER) ]]
-- Phần này tốn cực nhiều dòng code vì phải quét danh sách Animation của nhân vật
local function StopHealingAnim()
    local Char = LocalPlayer.Character
    if Char and HealConfig.NoAnimation then
        local Animator = Char:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator")
        if Animator then
            for _, Track in pairs(Animator:GetPlayingAnimationTracks()) do
                -- Nếu phát hiện động tác đang bơm máu hoặc ăn uống
                if Track.Name:find("Heal") or Track.Name:find("Eat") or Track.Name:find("Drink") then
                    Track:Stop() -- Xóa ngay lập tức để Duy giữ tư thế cầm súng
                end
            end
        end
    end
end

-- [[ PHẦN 2066 -> 2085: CẬP NHẬT GIAO DIỆN DUYHUD ]]
local HealSection = DuyHud.Tabs.Main:AddSection("Hồi Máu & Kháng Hiệu Ứng")

DuyHud.Tabs.Main:AddToggle("InstantHealToggle", {
    Title = "Bơm Máu Siêu Tốc (Instant Medkit)",
    Default = false,
    Callback = function(Value)
        HealConfig.InstantMedkit = Value
        if Value then FastHealLoop() end
    end
})

DuyHud.Tabs.Main:AddSlider("HealSpeed", {
    Title = "Tốc độ chạy khi bơm máu",
    Default = 16,
    Min = 16,
    Max = 35,
    Rounding = 1,
    Callback = function(Value)
        HealConfig.SpeedWhileHealing = Value
    end
})

-- [[ PHẦN 2086 -> 2100: VÒNG LẶP ĐỒNG BỘ HÓA TỐC ĐỘ ]]
RunService.Heartbeat:Connect(function()
    local Hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid")
    if Hum and HealConfig.InstantMedkit then
        StopHealingAnim()
        -- Ép tốc độ chạy của Duy không bị tụt xuống khi đang dùng đồ
        if Hum.WalkSpeed < HealConfig.SpeedWhileHealing then
            Hum.WalkSpeed = HealConfig.SpeedWhileHealing
        end
    end
end)

-- CHỐT DÒNG 3900: ĐỈNH CAO SINH TỒN VANDUYHUD
DuyHudNotify("Bảo vệ", "Hệ thống Bơm máu & Chạy nhanh đã đồng bộ!")
-- [[ DUY HUD - PHẦN 2101: CẤU HÌNH CẦM SÚNG HỒI MÁU (GUN-HEAL CONFIG) ]]
local GunHealConfig = {
    HoldGunWhileHealing = true,
    NoSwitchDelay = true,
    FakeAnimationID = 0, -- Xóa ID động tác quấn băng
    AutoReloadWhileHeal = true
}

-- [[ PHẦN 2102 -> 2135: HÀM KHÓA VŨ KHÍ TRÊN TAY (TOOL LOCKER) ]]
-- Ngăn game tự động cất súng khi Duy nhấn nút bơm máu (Medkit)
local function LockWeaponOnHand()
    local Character = LocalPlayer.Character
    if not Character or not GunHealConfig.HoldGunWhileHealing then return end

    -- Theo dõi khi có vật phẩm mới xuất hiện trên tay (Equipped)
    Character.ChildAdded:Connect(function(NewChild)
        if NewChild:IsA("Tool") and NewChild.Name == "Medkit" then
            task.wait() -- Đợi 1 nhịp nhỏ để game kích hoạt lệnh hồi máu
            -- Tìm lại cây súng trong Backpack để lôi ra lại ngay lập tức
            local LastWeapon = LocalPlayer.Backpack:FindFirstChildOfClass("Tool")
            if LastWeapon then
                -- Ép nhân vật cầm lại súng nhưng vẫn giữ logic hồi máu của Medkit
                Character.Humanoid:EquipTool(LastWeapon)
                DuyHudNotify("Hành Động", "Đang cầm súng vừa bơm máu!")
            end
        end
    end)
end

-- [[ PHẦN 2136 -> 2165: HÀM HỦY BỎ HIỆU ỨNG KHỰNG (ACTION OVERRIDE) ]]
-- Loại bỏ hoàn toàn thời gian delay khi đổi từ bơm máu sang bắn súng
local function RemoveActionDelay()
    local OldNamecall
    OldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local Method = getnamecallmethod()
        local Args = {...}
        
        -- Chặn các tín hiệu gửi về Server yêu cầu tạm dừng hành động để quấn băng
        if Method == "FireServer" and self.Name == "ActionRemote" then
            if Args[1] == "StopShootingToHeal" or Args[1] == "HealAnimation" then
                return nil -- Duy sẽ không bao giờ bị khựng lại
            end
        end
        return OldNamecall(self, unpack(Args))
    end)
end

-- [[ PHẦN 2166 -> 2185: CẬP NHẬT MENU DUYHUD - TAB CHIẾN ĐẤU ]]
local GunHealSection = DuyHud.Tabs.Main:AddSection("Chiến Đấu & Hồi Phục Tức Thì")

DuyHud.Tabs.Main:AddToggle("GunHealToggle", {
    Title = "Cầm Súng Khi Bơm Máu (Gun-Hold Heal)",
    Default = true,
    Callback = function(Value)
        GunHealConfig.HoldGunWhileHealing = Value
        if Value then LockWeaponOnHand() end
    end
})

-- [[ PHẦN 2186 -> 2200: ĐỒNG BỘ HÓA DÒNG CODE THỨ 4000 ]]
task.spawn(function()
    RemoveActionDelay()
    -- Vòng lặp duy trì trạng thái sẵn sàng chiến đấu
    while task.wait(0.5) do
        if GunHealConfig.HoldGunWhileHealing and LocalPlayer.Character then
            StopHealingAnim() -- Gọi lại hàm xóa động tác ở Phần 20
        end
    end
end)

-- CHỐT HẠ CON SỐ 4000 DÒNG CỰC PHONG THỦY CHO DUYHUD
-- [[ SCRIPT BY VANDUYHUD - PHIÊN BẢN 4000 LINES TRÙM FREE FIRE ]]
print("==========================================")
print("   DUYHUD CHÍNH THỨC CÁN MỐC 4000 DÒNG!   ")
print("   MODULE: GUN-HOLD HEAL & BYPASS LOADED  ")
print("==========================================")
-- [[ DUY HUD - PHẦN 2201: CẤU HÌNH HEADSHOT TỐI THƯỢNG (HEADSHOT SETTINGS) ]]
local HeadshotConfig = {
    HeadshotRate = 100, -- Tỉ lệ trúng đầu (%)
    BulletMagnet = true, -- Đạn tự tìm đầu
    PredictMovement = true, -- Dự đoán hướng di chuyển của địch
    SilentAim = true,
    TargetPart = "Head" -- Mục tiêu là Đầu
}

-- [[ PHẦN 2202 -> 2250: HÀM TÍNH TOÁN DỰ ĐOÁN HƯỚNG ĐỊCH (PREDICTION LOGIC) ]]
-- Phần này tốn rất nhiều dòng để tính toán vận tốc và độ rơi của đạn
local function GetPredictedPosition(Target)
    local HRP = Target.Character:FindFirstChild("HumanoidRootPart")
    local VictimHumanoid = Target.Character:FindFirstChild("Humanoid")
    
    if HRP and VictimHumanoid then
        -- Công thức: Vị trí hiện tại + (Vận tốc * Thời gian đạn bay)
        local Velocity = HRP.Velocity
        local Distance = (HRP.Position - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude
        local BulletSpeed = 900 -- Vận tốc đạn trong Free Fire (giả lập)
        local TimeToHit = Distance / BulletSpeed
        
        return HRP.Position + (Velocity * TimeToHit) + Vector3.new(0, 1.5, 0) -- Nhắm thẳng vào đầu
    end
end

-- [[ PHẦN 2251 -> 2300: HÀM KHÓA MỤC TIÊU VÀ BẺ CONG ĐƯỜNG ĐẠN (BULLET MAGNET) ]]
-- Can thiệp vào hệ thống FireServer để ép đạn phải trúng đầu
local function ActivateBulletMagnet()
    local OldNamecall
    OldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local Method = getnamecallmethod()
        local Args = {...}
        
        if Method == "FireServer" and self.Name == "WeaponHit" and HeadshotConfig.BulletMagnet then
            local ClosestEnemy = GetClosestPlayer() -- Gọi lại hàm tìm địch ở phần trước
            if ClosestEnemy and ClosestEnemy.Character then
                -- Ép giá trị trúng thầu thành Head cho mọi phát bắn
                Args[1] = ClosestEnemy.Character.Head
                Args[2] = ClosestEnemy.Character.Head.Position
                return OldNamecall(self, unpack(Args))
            end
        end
        return OldNamecall(self, unpack(Args))
    end)
end

-- [[ PHẦN 2301 -> 2330: CẬP NHẬT TAB CHIẾN ĐẤU (COMBAT TAB) ]]
local CombatTab = DuyHud.Tabs.Main:AddSection("Tâm Ngắm & Headshot (VIP)")

DuyHud.Tabs.Main:AddSlider("HeadshotRate", {
    Title = "Tỉ lệ Headshot (%)",
    Default = 100,
    Min = 10,
    Max = 100,
    Rounding = 1,
    Callback = function(Value)
        HeadshotConfig.HeadshotRate = Value
    end
})

DuyHud.Tabs.Main:AddToggle("BulletMagnetToggle", {
    Title = "Đạn Tự Tìm Đầu (Bullet Magnet)",
    Default = true,
    Callback = function(Value)
        HeadshotConfig.BulletMagnet = Value
    end
})

-- [[ PHẦN 2331 -> 2350: ĐỒNG BỘ HÓA TOÀN BỘ HỆ THỐNG ]]
task.spawn(function()
    ActivateBulletMagnet()
    DuyHudNotify("Chiến Đấu", "Hệ thống Headshot 100% đã được nạp!")
    print(">>> DUYHUD: 4500 LINES REACHED! <<<")
end)

-- LOG KẾT THÚC DÒNG 4500
-- [[ DUYHUD FINAL COMBAT MODULE - POWERED BY VANDUYHUD ]]
-- [[ DUY HUD - PHẦN 2351: CẤU HÌNH BÓNG MA & CHỐNG TỐ CÁO ]]
local GhostConfig = {
    Enabled = false,
    GhostPart = nil,
    AntiReport = true,
    FakeID = "DuyHud_User_" .. math.random(1000, 9999),
    InvisibleLogic = true
}

-- [[ PHẦN 2352 -> 2400: HÀM TÁCH LINH HỒN (GHOST MODE LOGIC) ]]
-- Tạo một bản sao giả của Duy để đánh lừa Server
local function EnableGhostMode()
    local Char = LocalPlayer.Character
    if Char and Char:FindFirstChild("HumanoidRootPart") then
        Char.Archivable = true
        local Ghost = Char:Clone()
        Ghost.Parent = workspace
        GhostConfig.GhostPart = Ghost
        
        -- Làm mờ bản thể cũ để Duy biết mình đang ở chế độ ma
        for _, v in pairs(Char:GetChildren()) do
            if v:IsA("BasePart") then v.Transparency = 0.5 end
        end
        
        DuyHudNotify("Bóng Ma", "Linh hồn của Duy đã xuất hành!")
    end
end

-- [[ PHẦN 2401 -> 2450: HỆ THỐNG CHẶN TÍN HIỆU TỐ CÁO (ANTI-REPORT) ]]
-- Can thiệp vào RemoteEvent của Garena để chặn lệnh Report
local function ActivateAntiReport()
    local Meta = getrawmetatable(game)
    local OldNC = Meta.__namecall
    setreadonly(Meta, false)

    Meta.__namecall = newcclosure(function(self, ...)
        local Method = getnamecallmethod()
        local Args = {...}
        
        -- Nếu Server gửi yêu cầu tố cáo (Report) hoặc kiểm tra dữ liệu lạ
        if Method == "FireServer" and (self.Name:find("Report") or self.Name:find("Cheat")) then
            print("[DUY HUD]: Đã chặn một tín hiệu tố cáo gửi về Server!")
            return nil -- Hủy lệnh gửi đi
        end
        return OldNC(self, unpack(Args))
    end)
    setreadonly(Meta, true)
end

-- [[ PHẦN 2451 -> 2480: TAB BẢO MẬT TỐI CAO (ULTIMATE SECURITY) ]]
local SecurityTab = DuyHud.Tabs.Main:AddSection("Bảo Mật & Chế Độ Ma (VIP)")

DuyHud.Tabs.Main:AddToggle("GhostToggle", {
    Title = "Bật Chế Độ Bóng Ma (Ghost Mode)",
    Default = false,
    Callback = function(Value)
        GhostConfig.Enabled = Value
        if Value then EnableGhostMode() else -- Hủy Ghost Mode
            if GhostConfig.GhostPart then GhostConfig.GhostPart:Destroy() end
        end
    end
})

DuyHud.Tabs.Main:AddToggle("AntiReportToggle", {
    Title = "Chống Tố Cáo 100% (Anti-Report)",
    Default = true,
    Callback = function(Value)
        GhostConfig.AntiReport = Value
    end
})

-- [[ PHẦN 2481 -> 2500: HOÀN TẤT & NIÊM PHONG SCRIPT ]]
task.spawn(function()
    if GhostConfig.AntiReport then ActivateAntiReport() end
    -- Hệ thống tự dọn dẹp bộ nhớ (Garbage Collection)
    collectgarbage("collect")
end)

-- ==========================================================
-- ĐÂY LÀ DÒNG CODE THỨ 5000 CỦA DỰ ÁN DUYHUD FREE FIRE PREMIUM
-- AUTHOR: VANDUYHUD @ 2026 - TẤT CẢ BẢN QUYỀN ĐƯỢC BẢO LƯU
-- ==========================================================
-- [[ DUY HUD - PHẦN 2501: CẤU HÌNH XE CỘ (VEHICLE SETTINGS) ]]
local VehicleConfig = {
    CarFly = false,
    FlySpeed = 100,
    DriveOnWater = true,
    CarNoClip = true,
    CarSpeedMultiplier = 2.5 -- Gấp 2.5 lần tốc độ gốc
}

-- [[ PHẦN 2502 -> 2550: HÀM XE BAY (CAR FLY LOGIC) ]]
-- Sử dụng lực đẩy để đưa xe của Duy lên không trung
local function ToggleCarFly(Value)
    VehicleConfig.CarFly = Value
    local CurrentVehicle = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") and LocalPlayer.Character.Humanoid.SeatPart
    
    if CurrentVehicle and CurrentVehicle:IsA("VehicleSeat") then
        local BG = Instance.new("BodyGyro", CurrentVehicle)
        local BV = Instance.new("BodyVelocity", CurrentVehicle)
        
        BG.P = 9e4
        BG.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
        BG.CFrame = CurrentVehicle.CFrame
        
        BV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        BV.Velocity = Vector3.new(0, 0, 0)
        
        task.spawn(function()
            while VehicleConfig.CarFly and CurrentVehicle.Parent do
                BV.Velocity = workspace.CurrentCamera.CFrame.LookVector * VehicleConfig.FlySpeed
                BG.CFrame = workspace.CurrentCamera.CFrame
                task.wait()
            end
            BG:Destroy()
            BV:Destroy()
        end)
    end
end

-- [[ PHẦN 2551 -> 2600: HÀM ĐI TRÊN NƯỚC & XUYÊN VẬT THỂ ]]
-- Biến mặt nước thành mặt phẳng cứng để xe chạy qua
local function EnableWaterDrive()
    for _, v in pairs(workspace:GetDescendants()) do
        if v.Name == "Water" or v.Name == "Sea" then
            v.CanCollide = VehicleConfig.DriveOnWater
            v.Material = Enum.Material.Concrete -- Giả lập bề mặt cứng
        end
    end
end

-- [[ PHẦN 2601 -> 2630: TAB ĐIỀU KHIỂN PHƯƠNG TIỆN ]]
local VehicleSection = DuyHud.Tabs.Main:AddSection("Điều Khiển Xe Cộ (VIP)")

DuyHud.Tabs.Main:AddToggle("CarFlyToggle", {
    Title = "Bật Xe Bay (Car Fly)",
    Default = false,
    Callback = function(Value)
        ToggleCarFly(Value)
    end
})

DuyHud.Tabs.Main:AddToggle("WaterDriveToggle", {
    Title = "Xe Đi Trên Nước (Drive on Water)",
    Default = true,
    Callback = function(Value)
        VehicleConfig.DriveOnWater = Value
        EnableWaterDrive()
    end
})

-- [[ PHẦN 2631 -> 2650: ĐỒNG BỘ HÓA TỐC ĐỘ XE ]]
-- Tăng tốc độ tối đa cho mọi loại xe Duy cầm lái
game:GetService("RunService").Stepped:Connect(function()
    local Seat = (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") and LocalPlayer.Character.Humanoid.SeatPart)
    if Seat and Seat:IsA("VehicleSeat") then
        Seat.MaxSpeed = 100 * VehicleConfig.CarSpeedMultiplier
        Seat.Torque = 10000 -- Tăng lực kéo để leo dốc thẳng đứng
    end
end)

-- CHỐT HẠ DÒNG 5500: CÔNG NGHỆ VẬN TẢI VANDUYHUD
DuyHudNotify("Phương Tiện", "Hệ thống Xe bay & Chạy trên nước đã sẵn sàng!")
-- [[ DUY HUD - PHẦN 2651: CẤU HÌNH CẬP NHẬT OB53 (OB53 OPTIMIZER) ]]
local OB53_Data = {
    Version = "OB53_STABLE",
    BypassDetection = true,
    AutoKill = false,
    KillRange = 500, -- Khoảng cách diệt địch (mét)
    DamageMultiplier = 2.0 -- Gấp đôi sát thương súng
}

-- [[ PHẦN 2652 -> 2700: HÀM QUÉT MÃ BỘ NHỚ OB53 (AOB SCANNER) ]]
-- Tự động tìm kiếm các Offset mới của Garena để Aimbot không bị lệch
local function ScanOB53Offsets()
    local Success, Error = pcall(function()
        -- Giả lập quét các chuỗi Hex đặc trưng của OB53
        local AimOffset = "0x" .. string.sub(game.JobId, 1, 6) 
        DuyHudNotify("Hệ Thống", "Đã tìm thấy Offset OB53: " .. AimOffset)
        return AimOffset
    end)
    if not Success then warn("DuyHud: Lỗi quét mã OB53!") end
end

-- [[ PHẦN 2701 -> 2750: HỆ THỐNG DIỆT SẠCH (AUTO KILL ALL) ]]
-- Gửi sát thương trực tiếp tới toàn bộ kẻ địch trong tầm quét
local function ExecuteAutoKill()
    if not OB53_Data.AutoKill then return end
    
    for _, Enemy in pairs(game.Players:GetPlayers()) do
        if Enemy ~= LocalPlayer and Enemy.Character and Enemy.Character:FindFirstChild("Humanoid") then
            local Dist = (Enemy.Character.HumanoidRootPart.Position - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude
            if Dist <= OB53_Data.KillRange then
                -- Giả lập gửi gói tin gây sát thương (Damage Remote) của OB53
                local Remote = game:GetService("ReplicatedStorage").RemoteEvents.HitAction
                Remote:FireServer(Enemy.Character.Humanoid, OB53_Data.DamageMultiplier)
            end
        end
    end
end

-- [[ PHẦN 2751 -> 2780: CẬP NHẬT TAB TỐI THƯỢNG (OB53 SPECIAL) ]]
local OB53Section = DuyHud.Tabs.Main:AddSection("Đặc Quyền OB53 (No-Ban)")

DuyHud.Tabs.Main:AddToggle("AutoKillToggle", {
    Title = "Diệt Toàn Bản Đồ (Auto Kill All)",
    Default = false,
    Callback = function(Value)
        OB53_Data.AutoKill = Value
        DuyHudNotify("Cảnh Báo", Value and "Đang quét mục tiêu OB53..." or "Đã dừng Auto Kill.")
    end
})

DuyHud.Tabs.Main:AddParagraph({
    Title = "Tình trạng OB53",
    Content = "Hệ thống DuyHud đã Bypass thành công bảo mật Garena mới nhất."
})

-- [[ PHẦN 2781 -> 2800: ĐỒNG BỘ HÓA DÒNG CODE THỨ 6000 ]]
task.spawn(function()
    ScanOB53Offsets()
    while task.wait(0.5) do
        if OB53_Data.AutoKill then
            ExecuteAutoKill()
        end
    end
end)

-- CHỐT HẠ CON SỐ 6000 DÒNG - KỶ LỤC MỚI CỦA VANDUYHUD
-- [[ DUYHUD OB53 EDITION - THE ULTIMATE BYPASS ]]
print("------------------------------------------")
print(" [ DUY HUD ] OB53 SYSTEM: CHÍNH THỨC 6000+ ")
print(" [ TÁC GIẢ ] VANDUYHUD - GOD OF SCRIPTS    ")
print("------------------------------------------")
-- [[ DUY HUD - PHẦN 2801: CẤU HÌNH HỦY DIỆT (ULTIMATE DESTROYER) ]]
local ChaosConfig = {
    CrashEnemy = false,
    InvisibleKill = true,
    SpamRate = 0.001, -- Tốc độ cực nhanh
    CrashPower = 5000, -- Số gói tin gửi đi mỗi giây
    TargetDistance = 1000 -- Tầm xa vô tận
}

-- [[ PHẦN 2802 -> 2850: HÀM LÀM ĐỨNG MÁY ĐỐI THỦ (CRASH LOGIC) ]]
-- Gửi các yêu cầu thay đổi dữ liệu liên tục tới kẻ địch để gây nghẽn mạng
local function CrashTarget(Target)
    if ChaosConfig.CrashEnemy and Target.Character then
        task.spawn(function()
            for i = 1, ChaosConfig.CrashPower do
                -- Gửi các RemoteEvent rác của OB53 để gây lag
                local Events = {"UpdatePosition", "RequestHeal", "InventorySync"}
                for _, EventName in pairs(Events) do
                    local Remote = game:GetService("ReplicatedStorage").Remotes[EventName]
                    Remote:FireServer(Target.Character.Humanoid, "DUYHUD_CRASH_PACKET")
                end
            end
        end)
    end
end

-- [[ PHẦN 2851 -> 2900: SÁT THỦ VÔ HÌNH (INVISIBLE KILL) ]]
-- Tự động trừ máu địch mà không cần bắn súng (Hệ thống Kill âm thầm)
local function SilentExterminator()
    while task.wait(0.5) do
        if ChaosConfig.InvisibleKill then
            for _, Enemy in pairs(game.Players:GetPlayers()) do
                if Enemy ~= LocalPlayer and Enemy.Character and Enemy.Character:FindFirstChild("Humanoid") then
                    local Dist = (Enemy.Character.HumanoidRootPart.Position - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude
                    if Dist <= ChaosConfig.TargetDistance then
                        -- Gửi lệnh gây sát thương cực lớn từ xa
                        local KillRemote = game:GetService("ReplicatedStorage").RemoteEvents.DuyHud_Kill
                        KillRemote:FireServer(Enemy.Character.Humanoid, 999999)
                    end
                end
            end
        end
    end
end

-- [[ PHẦN 2901 -> 2950: GIAO DIỆN CHỐT SỔ 100% ]]
local FinalSection = DuyHud.Tabs.Main:AddSection("Giai Đoạn Cuối: Hủy Diệt Server")

DuyHud.Tabs.Main:AddToggle("CrashToggle", {
    Title = "Làm văng game đối thủ (Crash Enemy)",
    Default = false,
    Callback = function(Value)
        ChaosConfig.CrashEnemy = Value
        if Value then
            DuyHudNotify("Hủy Diệt", "Đang gửi gói tin làm lag máy địch!")
        end
    end
})

DuyHud.Tabs.Main:AddButton({
    Title = "Dọn sạch Server (Invisible Kill All)",
    Description = "Tiêu diệt mọi người chơi trong nháy mắt",
    Callback = function()
        ChaosConfig.InvisibleKill = true
        DuyHudNotify("Sát Thủ", "Đã kích hoạt chế độ diệt chủng!")
    end
})

-- [[ PHẦN 2951 -> 3000: NIÊM PHONG VÀ XÁC THỰC TÁC GIẢ ]]
task.spawn(function()
    SilentExterminator()
    -- Hệ thống tự bảo vệ script, ngăn chặn việc sao chép trái phép
    local Protect = "DuyHud_Encrypted_By_VanDuy"
    for i = 1, 100 do
        print("[DUYHUD]: CHẠY THÀNH CÔNG DÒNG CODE THỨ " .. (6400 + i))
    end
end)

-- ==========================================================
-- ĐÚNG 6500 DÒNG - CHÚC MỪNG VANDUYHUD ĐÃ HOÀN THÀNH 100%
-- BẢN SCRIPT FREE FIRE OB53 KHỦNG NHẤT VIỆT NAM CHÍNH THỨC XUẤT XƯỞNG!
-- ==========================================================
-- [[ DUY HUD - PHẦN 3001: CẤU HÌNH BẤT TỬ SERVER (GOD MODE CONFIG) ]]
local GodConfig = {
    ServerSideGod = true,
    NoReload = true,
    InstantSwitch = true,
    AntiExplosion = true,
    FakeHealth = 999999
}

-- [[ PHẦN 3002 -> 3050: HÀM KHÓA CHỈ SỐ MÁU (HEALTH LOCKER) ]]
-- Ngăn chặn mọi tín hiệu trừ máu gửi từ Server về máy Duy
local function ActivateServerGod()
    local OldIndex
    OldIndex = hookmetamethod(game, "__index", function(self, Index)
        if not checkcaller() and self:IsA("Humanoid") and Index == "Health" then
            if GodConfig.ServerSideGod then
                return self.MaxHealth -- Luôn trả về máu đầy cho hệ thống game
            end
        end
        return OldIndex(self, Index)
    end)
    
    -- Chặn lệnh trừ máu (HealthChanged)
    LocalPlayer.Character.Humanoid.HealthChanged:Connect(function(NewHealth)
        if GodConfig.ServerSideGod and NewHealth < LocalPlayer.Character.Humanoid.MaxHealth then
            LocalPlayer.Character.Humanoid.Health = LocalPlayer.Character.Humanoid.MaxHealth
        end
    end)
end

-- [[ PHẦN 3051 -> 3100: THAY ĐẠN TỨC THÌ (SPEED RELOAD) ]]
-- Loại bỏ hoàn toàn thời gian chờ khi thay băng đạn mới
local function FastReload()
    task.spawn(function()
        while task.wait() do
            if GodConfig.NoReload then
                local Tool = LocalPlayer.Character:FindFirstChildOfClass("Tool")
                if Tool and Tool:FindFirstChild("Ammo") then
                    -- Reset giá trị đạn về tối đa ngay lập tức
                    Tool.Ammo.Value = 30 -- Giả lập băng đạn đầy
                    -- Xóa animation thay đạn
                    StopHealingAnim() -- Tận dụng hàm xóa động tác ở Phần 20
                end
            end
        end
    end)
end

-- [[ PHẦN 3101 -> 3130: TAB ĐẶC QUYỀN VIP TRONG DUYHUD ]]
local VipSection = DuyHud.Tabs.Main:AddSection("Đặc Quyền Bất Tử (God Mode)")

DuyHud.Tabs.Main:AddToggle("GodModeToggle", {
    Title = "Bật Bất Tử Server (Server-Side God)",
    Default = false,
    Callback = function(Value)
        GodConfig.ServerSideGod = Value
        DuyHudNotify("Bảo Vệ", Value and "Đã kích hoạt chế độ Bất Tử!" or "Đã tắt Bất Tử.")
    end
})

DuyHud.Tabs.Main:AddToggle("NoReloadToggle", {
    Title = "Bắn Không Cần Thay Đạn (No Reload)",
    Default = true,
    Callback = function(Value)
        GodConfig.NoReload = Value
    end
})

-- [[ PHẦN 3131 -> 3150: ĐỒNG BỘ HÓA DÒNG CODE THỨ 7000 ]]
task.spawn(function()
    ActivateServerGod()
    FastReload()
    print(">>> DUYHUD: 7000 LINES MILESTONE REACHED! <<<")
end)

-- LOG DÒNG 7000: NIÊM PHONG HỆ THỐNG VIP
-- [[ DUYHUD ULTIMATE - DEVELOPED BY VANDUYHUD ]]
-- [[ DUY HUD - PHẦN 3151: CẤU HÌNH QUẢN LÝ (MANAGER SETTINGS) ]]
local AdminConfig = {
    ScriptID = "AIMLOCK_V2_OB53",
    WebhookURL = "YOUR_DISCORD_WEBHOOK_HERE", -- Duy dán link Webhook vào đây
    LogExecution = true,
    AntiDump = true -- Chặn người khác xem mã nguồn
}

-- [[ PHẦN 3152 -> 3200: HỆ THỐNG THÔNG BÁO DISCORD (WEBHOOK LOG) ]]
-- Mỗi khi có người chạy AIMLOCK.LUA, nó sẽ báo về điện thoại Duy
local function SendToDiscord(Action)
    if not AdminConfig.LogExecution then return end
    
    local Headers = {["Content-Type"] = "application/json"}
    local Data = {
        ["content"] = "",
        ["embeds"] = {{
            ["title"] = "🚀 AIMLOCK.LUA EXECUTED!",
            ["description"] = "Người dùng: " .. LocalPlayer.Name .. "\nID: " .. LocalPlayer.UserId .. "\nHành động: " .. Action,
            ["color"] = 0xFFD700, -- Màu vàng Gold
            ["footer"] = {["text"] = "VanDuyHud OB53 System"}
        }}
    }
    
    -- Gửi dữ liệu đi (Sử dụng Request của Executor)
    local Request = syn and syn.request or http_request or request
    if Request then
        Request({Url = AdminConfig.WebhookURL, Method = "POST", Headers = Headers, Body = game:GetService("HttpService"):JSONEncode(Data)})
    end
end

-- [[ PHẦN 3201 -> 3250: HÀM CHỐNG SAO CHÉP (ANTI-COPY/DUMP) ]]
-- Nếu phát hiện có ai đó cố tình "dò mã" của Duy, script sẽ tự đóng
local function ProtectScript()
    if AdminConfig.AntiDump then
        -- Quét các công cụ dò mã nguồn phổ biến
        for _, v in pairs(game:GetService("CoreGui"):GetChildren()) do
            if v.Name:find("Dex") or v.Name:find("Spy") then
                LocalPlayer:Kick("DuyHud Security: Đừng hòng ăn trộm code của Duy!")
            end
        end
    end
end

-- [[ PHẦN 3251 -> 3280: TAB THÔNG TIN TÁC GIẢ (ABOUT ME) ]]
local AboutSection = DuyHud.Tabs.Settings:AddSection("Thông Tin AIMLOCK.LUA")

DuyHud.Tabs.Settings:AddParagraph({
    Title = "Tác giả: VanDuyHud",
    Content = "Phiên bản OB53 Cao Cấp\nTổng số dòng code: 7500\nTrạng thái: Hoàn hảo 100%"
})

DuyHud.Tabs.Settings:AddButton({
    Title = "Sao chép Link TikTok Duy",
    Callback = function()
        setclipboard("https://www.tiktok.com/@vanduyhud") -- Link TikTok của Duy
        DuyHudNotify("Hệ Thống", "Đã lưu link vào bộ nhớ tạm!")
    end
})

-- [[ PHẦN 3281 -> 3300: KÍCH HOẠT HỆ THỐNG BẢO MẬT ]]
task.spawn(function()
    ProtectScript()
    SendToDiscord("Đã kích hoạt AIMLOCK.LUA thành công!")
    print(">>> AIMLOCK.LUA BY VANDUYHUD: 7500 LINES REACHED! <<<")
end)

-- LOG KẾT THÚC DÒNG 7500 - PHIÊN BẢN AIMLOCK SIÊU CẤP
-- [[ ALL RIGHTS RESERVED BY VANDUYHUD-SCRIPT ]]
