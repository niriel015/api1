-- Lola Hub | Winter Royale Christmas Edition 3.0.0
-- Redesign natalino: midnight evergreen, ruby red, champagne gold e neve.
-- Dependencia: Icons.lua e carregado do repositorio original via HttpGet/loadstring.
-- Requer um executor Roblox que suporte HttpGet, loadstring e as funcoes de arquivo usadas pelo painel.

local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local ContentProvider = game:GetService("ContentProvider")
local Player = Players.LocalPlayer
local PlayerMouse = Player:GetMouse()

-- IMAGEM DO PAINEL LOLA HUB:
-- 1) Envie o arquivo Lola_Hub_Painel_Fundo.png para o Roblox como imagem/decal.
-- 2) Copie o ID publicado e substitua o texto abaixo pelo numero do asset.
local LOLA_PANEL_IMAGE_ID = "88947787202799"

local lolalib = {
	Themes = {
		Obsidian = {
			["Color Hub 1"] = ColorSequence.new({
				ColorSequenceKeypoint.new(0.00, Color3.fromRGB(4, 13, 12)),
				ColorSequenceKeypoint.new(0.52, Color3.fromRGB(8, 28, 24)),
				ColorSequenceKeypoint.new(1.00, Color3.fromRGB(42, 10, 19))
			}),
			["Color Hub 2"] = Color3.fromRGB(7, 18, 16),
			["Color Stroke"] = Color3.fromRGB(179, 48, 59),
			["Color Theme"] = Color3.fromRGB(218, 177, 105),
			["Color Text"] = Color3.fromRGB(250, 241, 220),
			["Color Dark Text"] = Color3.fromRGB(174, 190, 178)
		},
		Darker = {
			["Color Hub 1"] = ColorSequence.new({
				ColorSequenceKeypoint.new(0.00, Color3.fromRGB(4, 13, 12)),
				ColorSequenceKeypoint.new(0.50, Color3.fromRGB(8, 28, 24)),
				ColorSequenceKeypoint.new(1.00, Color3.fromRGB(42, 10, 19))
			}),
			["Color Hub 2"] = Color3.fromRGB(7, 18, 16),
			["Color Stroke"] = Color3.fromRGB(179, 48, 59),
			["Color Theme"] = Color3.fromRGB(218, 177, 105),
			["Color Text"] = Color3.fromRGB(250, 241, 220),
			["Color Dark Text"] = Color3.fromRGB(174, 190, 178)
		}
	},
	Info = {
		Version = "3.0.0"
	},
	Save = {
		-- Dimensoes-base desenhadas para escala adaptativa em desktop e notebook.
		UISize = {1560, 878},
		TabSize = 373,
		Theme = "Obsidian"
	},
	Settings = {},
	Connection = {},
	Instances = {},
	Elements = {},
	Options = {},
	Flags = {},
	Tabs = {},
	Icons = loadstring(game:HttpGet("https://raw.githubusercontent.com/XenTz-Z/RedzLibV5/refs/heads/main/Icons.lua"))()
}

local CameraForScale = workspace.CurrentCamera
local ViewportSize = CameraForScale and CameraForScale.ViewportSize or Vector2.new(1366, 768)
-- Mantem o painel dentro da tela, sem multiplicar a janela por escalas gigantes.
-- Escala responsiva para a janela maior: prioriza caber na tela sem cortar o painel.
local UIScale = math.clamp(math.min(ViewportSize.X / 1600, ViewportSize.Y / 920), 0.62, 1.0)

local Settings = lolalib.Settings
local Flags = lolalib.Flags

local SetProps, SetChildren, InsertTheme, Create do
	InsertTheme = function(Instance, Type)
		table.insert(lolalib.Instances, {
			Instance = Instance,
			Type = Type
		})
		return Instance
	end
	
	SetChildren = function(Instance, Children)
		if Children then
			table.foreach(Children, function(_,Child)
				Child.Parent = Instance
			end)
		end
		return Instance
	end
	
	SetProps = function(Instance, Props)
		if Props then
			table.foreach(Props, function(prop, value)
				Instance[prop] = value
			end)
		end
		return Instance
	end
	
	Create = function(...)
		local args = {...}
		if type(args) ~= "table" then return end
		local new = Instance.new(args[1])
		local Children = {}
		
		if type(args[2]) == "table" then
			SetProps(new, args[2])
			SetChildren(new, args[3])
			Children = args[3] or {}
		elseif typeof(args[2]) == "Instance" then
			new.Parent = args[2]
			SetProps(new, args[3])
			SetChildren(new, args[4])
			Children = args[4] or {}
		end
		return new
	end
	
	local function Save(file)
		if readfile and isfile and isfile(file) then
			local decode = HttpService:JSONDecode(readfile(file))
			
			if type(decode) == "table" then
				if rawget(decode, "UISize") then lolalib.Save["UISize"] = decode["UISize"] end
				if rawget(decode, "TabSize") then lolalib.Save["TabSize"] = decode["TabSize"] end
				if rawget(decode, "Theme") and VerifyTheme(decode["Theme"]) then lolalib.Save["Theme"] = decode["Theme"] end
			end
		end
	end
	
	pcall(Save, "Lola Hub.json")
	-- Migra o tamanho antigo padrao para a nova arte mais larga.
	-- Tamanhos personalizados do usuario continuam preservados.
	if type(lolalib.Save.UISize) == "table" and ((lolalib.Save.UISize[1] == 1440 and lolalib.Save.UISize[2] == 786) or (lolalib.Save.UISize[1] == 1560 and lolalib.Save.UISize[2] == 790)) then
		lolalib.Save.UISize = {1560, 878}
	end
end

local Funcs = {} do
	function Funcs:InsertCallback(tab, func)
		if type(func) == "function" then
			table.insert(tab, func)
		end
		return func
	end
	
	function Funcs:FireCallback(tab, ...)
		local callbackArgs = table.pack(...)
		for _,v in ipairs(tab) do
			if type(v) == "function" then
				local callback = v
				task.spawn(function()
					local ok, err = pcall(callback, table.unpack(callbackArgs, 1, callbackArgs.n))
					if not ok then
						warn("[Lola Hub] Erro em um botao/controle: " .. tostring(err))
					end
				end)
			end
		end
	end
	
	function Funcs:ToggleVisible(Obj, Bool)
		Obj.Visible = Bool ~= nil and Bool or Obj.Visible
	end
	
	function Funcs:ToggleParent(Obj, Bool, Parent)
		if Bool ~= nil then
			Obj.Parent = Bool and Parent or nil
		else
			Obj.Parent = not Obj.Parent and Parent or nil
		end
	end
	
	function Funcs:GetConnectionFunctions(ConnectedFuncs, func)
		local Connected = { Function = func, Connected = true }
		
		function Connected:Disconnect()
			if self.Connected then
				table.remove(ConnectedFuncs, table.find(ConnectedFuncs, self.Function))
				self.Connected = false
			end
		end
		
		function Connected:Fire(...)
			if self.Connected then
				task.spawn(self.Function, ...)
			end
		end
		
		return Connected
	end
	
	function Funcs:GetCallback(Configs, index)
		local func = Configs[index] or Configs.Callback or function()end
		
		if type(func) == "table" then
			return ({function(Value) func[1][func[2]] = Value end})
		end
		return {func}
	end
end

local Connections, Connection = {}, lolalib.Connection do
	local function NewConnectionList(List)
		if type(List) ~= "table" then return end
		
		for _,CoName in ipairs(List) do
			local ConnectedFuncs, Connect = {}, {}
			Connection[CoName] = Connect
			Connections[CoName] = ConnectedFuncs
			Connect.Name = CoName
			
			function Connect:Connect(func)
				if type(func) == "function" then
					table.insert(ConnectedFuncs, func)
					return Funcs:GetConnectionFunctions(ConnectedFuncs, func)
				end
			end
			
			function Connect:Once(func)
				if type(func) == "function" then
					local Connected;
					
					local _NFunc;_NFunc = function(...)
						task.spawn(func, ...)
						Connected:Disconnect()
					end
					
					Connected = Funcs:GetConnectionFunctions(ConnectedFuncs, _NFunc)
					return Connected
				end
			end
		end
	end
	
	function Connection:FireConnection(CoName, ...)
		local Connection = type(CoName) == "string" and Connections[CoName] or Connections[CoName.Name]
		for _,Func in pairs(Connection) do
			task.spawn(Func, ...)
		end
	end
	
	NewConnectionList({"FlagsChanged", "ThemeChanged", "FileSaved", "ThemeChanging", "OptionAdded"})
end

local GetFlag, SetFlag, CheckFlag do
	CheckFlag = function(Name)
		return type(Name) == "string" and Flags[Name] ~= nil
	end
	
	GetFlag = function(Name)
		return type(Name) == "string" and Flags[Name]
	end
	
	SetFlag = function(Flag, Value)
		if Flag and (Value ~= Flags[Flag] or type(Value) == "table") then
			Flags[Flag] = Value
			Connection:FireConnection("FlagsChanged", Flag, Value)
		end
	end
	
	local db
	Connection.FlagsChanged:Connect(function(Flag, Value)
		local ScriptFile = Settings.ScriptFile
		if not db and ScriptFile and writefile then
			db=true;task.wait(0.1);db=false
			
			local Success, Encoded = pcall(function()
				-- local _Flags = {}
				-- for _,Flag in pairs(Flags) do _Flags[_] = Flag.Value end
				return HttpService:JSONEncode(Flags)
			end)
			
			if Success then
				local Success = pcall(writefile, ScriptFile, Encoded)
				if Success then
					Connection:FireConnection("FileSaved", "Script-Flags", ScriptFile, Encoded)
				end
			end
		end
	end)
end

local PreviousGui = CoreGui:FindFirstChild("Lola Hub")
if PreviousGui then PreviousGui:Destroy() end

local ScreenGui = Create("ScreenGui", CoreGui, {
	Name = "Lola Hub",
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ResetOnSpawn = false
}, {
	Create("UIScale", {
		Scale = UIScale,
		Name = "Scale"
	})
})

-- Abertura cinematográfica curta: camada visual, sem bloquear a criação dos módulos.
do
	local Splash = Create("Frame", ScreenGui, {
		Name = "LolaIntro",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(5, 5, 10),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 100
	})
	local SplashGradient = Create("UIGradient", Splash, {
		Rotation = 35,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(5, 5, 10)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(22, 13, 38)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 8, 14))
		})
	})
	local Brand = Create("TextLabel", Splash, {
		Name = "Brand",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.44),
		Size = UDim2.fromOffset(420, 64),
		BackgroundTransparency = 1,
		Text = "LOLA  WINTER",
		Font = Enum.Font.GothamBlack,
		TextSize = 34,
		TextColor3 = Color3.fromRGB(238, 218, 177),
		TextTransparency = 1,
		ZIndex = 101
	})
	local Sub = Create("TextLabel", Splash, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.53),
		Size = UDim2.fromOffset(420, 24),
		BackgroundTransparency = 1,
		Text = "A PREMIUM CHRISTMAS EXPERIENCE",
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = Color3.fromRGB(177, 151, 219),
		TextTransparency = 1,
		ZIndex = 101
	})
	local Track = Create("Frame", Splash, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.61),
		Size = UDim2.fromOffset(220, 3),
		BackgroundColor3 = Color3.fromRGB(49, 40, 65),
		BorderSizePixel = 0,
		ZIndex = 101
	})
	local Fill = Create("Frame", Track, {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromRGB(202, 165, 99),
		BorderSizePixel = 0,
		ZIndex = 102
	})
	TweenService:Create(Brand, TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {TextTransparency = 0}):Play()
	TweenService:Create(Sub, TweenInfo.new(0.65, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, 0.12), {TextTransparency = 0.12}):Play()
	TweenService:Create(Fill, TweenInfo.new(1.05, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.fromScale(1, 1)}):Play()
	task.delay(1.45, function()
		if Splash and Splash.Parent then
			TweenService:Create(Splash, TweenInfo.new(0.35, Enum.EasingStyle.Quint), {BackgroundTransparency = 1}):Play()
			for _, item in ipairs(Splash:GetDescendants()) do
				if item:IsA("TextLabel") then
					TweenService:Create(item, TweenInfo.new(0.25), {TextTransparency = 1}):Play()
				elseif item:IsA("Frame") then
					TweenService:Create(item, TweenInfo.new(0.25), {BackgroundTransparency = 1}):Play()
				end
			end
			task.wait(0.38)
			if Splash then Splash:Destroy() end
		end
	end)
end

local function GetStr(val)
	if type(val) == "function" then
		return val()
	end
	return val
end

local function ConnectSave(Instance, func)
	Instance.InputBegan:Connect(function(Input)
		if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
			while UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do task.wait()
			end
		end
		func()
	end)
end

local function CreateTween(Configs)
	local Instance = Configs[1] or Configs.Instance
	local Prop = Configs[2] or Configs.Prop
	local NewVal = Configs[3] or Configs.NewVal
	local Time = Configs[4] or Configs.Time or 0.5
	local TweenWait = Configs[5] or Configs.wait or false
	local TweenInfo = TweenInfo.new(Time, Enum.EasingStyle.Quint)
	
	local Tween = TweenService:Create(Instance, TweenInfo, {[Prop] = NewVal})
	Tween:Play()
	if TweenWait then
		Tween.Completed:Wait()
	end
	return Tween
end

local function MakeDrag(Instance)
	task.spawn(function()
		SetProps(Instance, {
			Active = true,
			AutoButtonColor = false
		})
		
		local DragStart, StartPos, InputOn
		
		local function Update(Input)
			local delta = Input.Position - DragStart
			local Position = UDim2.new(StartPos.X.Scale, StartPos.X.Offset + delta.X / UIScale, StartPos.Y.Scale, StartPos.Y.Offset + delta.Y / UIScale)
			-- Instance.Position = Position
			CreateTween({Instance, "Position", Position, 0.35})
		end
		
		Instance.MouseButton1Down:Connect(function()
			InputOn = true
		end)
		
		Instance.InputBegan:Connect(function(Input)
			if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
				StartPos = Instance.Position
				DragStart = Input.Position
				
				while UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do RunService.Heartbeat:Wait()
					if InputOn then
						Update(Input)
					end
				end
				InputOn = false
			end
		end)
	end)
	return Instance
end

local function VerifyTheme(Theme)
	for name,_ in pairs(lolalib.Themes) do
		if name == Theme then
			return true
		end
	end
end

local function SaveJson(FileName, save)
	if writefile then
		local json = HttpService:JSONEncode(save)
		writefile(FileName, json)
	end
end

local Theme = lolalib.Themes[lolalib.Save.Theme]

local function AddEle(Name, Func)
	lolalib.Elements[Name] = Func
end

local function Make(Ele, Instance, props, ...)
	local Element = lolalib.Elements[Ele](Instance, props, ...)
	return Element
end

AddEle("Corner", function(parent, CornerRadius)
	local New = Create("UICorner", parent, {
		CornerRadius = CornerRadius or UDim.new(0, 7)
	})
	return New
end)

AddEle("Stroke", function(parent, props, ...)
	local args = {...}
	local New = InsertTheme(SetProps(Create("UIStroke", parent, {
		Color = args[1] or Theme["Color Stroke"],
		Thickness = args[2] or 1,
		ApplyStrokeMode = "Border"
	}), props), "Stroke")
	return New
end)

AddEle("Button", function(parent, props, ...)
	local args = {...}
	local New = InsertTheme(SetProps(Create("TextButton", parent, {
		Text = "",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme["Color Hub 2"],
		AutoButtonColor = false
	}), props), "Frame")
	
	New.MouseEnter:Connect(function()
		New.BackgroundTransparency = 0.4
	end)
	New.MouseLeave:Connect(function()
		New.BackgroundTransparency = 0
	end)
	if args[1] then
		New.Activated:Connect(args[1])
	end
	return New
end)

AddEle("Gradient", function(parent, props, ...)
	local args = {...}
	local New = InsertTheme(SetProps(Create("UIGradient", parent, {
		Color = Theme["Color Hub 1"]
	}), props), "Gradient")
	return New
end)

local function ButtonFrame(Instance, Title, Description, HolderSize)
	local TitleL = InsertTheme(Create("TextLabel", {
		Font = Enum.Font.GothamMedium,
		TextColor3 = Theme["Color Text"],
		Size = UDim2.new(1, -20),
		AutomaticSize = "Y",
		Position = UDim2.new(0, 0, 0.5),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		TextTruncate = "AtEnd",
		TextSize = 10,
		TextXAlignment = "Left",
		Text = "",
		RichText = true
	}), "Text")
	
	local DescL = InsertTheme(Create("TextLabel", {
		Font = Enum.Font.Gotham,
		TextColor3 = Theme["Color Dark Text"],
		Size = UDim2.new(1, -20),
		AutomaticSize = "Y",
		Position = UDim2.new(0, 12, 0, 15),
		BackgroundTransparency = 1,
		TextWrapped = true,
		TextSize = 8,
		TextXAlignment = "Left",
		Text = "",
		RichText = true
	}), "DarkText")

	local Frame = Make("Button", Instance, {
		Size = UDim2.new(1, 0, 0, 44),
		AutomaticSize = "Y",
		Name = "Option"
	})Make("Corner", Frame, UDim.new(0, 6))
	
	LabelHolder = Create("Frame", Frame, {
		AutomaticSize = "Y",
		BackgroundTransparency = 1,
		Size = HolderSize,
		Position = UDim2.new(0, 10, 0),
		AnchorPoint = Vector2.new(0, 0)
	}, {
		Create("UIListLayout", {
			SortOrder = "LayoutOrder",
			VerticalAlignment = "Center",
			Padding = UDim.new(0, 2)
		}),
		Create("UIPadding", {
			PaddingBottom = UDim.new(0, 5),
			PaddingTop = UDim.new(0, 5)
		}),
		TitleL,
		DescL,
	})
	
	local Label = {}
	function Label:SetTitle(NewTitle)
		if type(NewTitle) == "string" and NewTitle:gsub(" ", ""):len() > 0 then
			TitleL.Text = NewTitle
		end
	end
	function Label:SetDesc(NewDesc)
		if type(NewDesc) == "string" and NewDesc:gsub(" ", ""):len() > 0 then
			DescL.Visible = true
			DescL.Text = NewDesc
			LabelHolder.Position = UDim2.new(0, 10, 0)
			LabelHolder.AnchorPoint = Vector2.new(0, 0)
		else
			DescL.Visible = false
			DescL.Text = ""
			LabelHolder.Position = UDim2.new(0, 10, 0.5)
			LabelHolder.AnchorPoint = Vector2.new(0, 0.5)
		end
	end
	
	Label:SetTitle(Title)
	Label:SetDesc(Description)
	return Frame, Label
end

local function GetColor(Instance)
	if Instance:IsA("Frame") then
		return "BackgroundColor3"
	elseif Instance:IsA("ImageLabel") then
		return "ImageColor3"
	elseif Instance:IsA("TextLabel") then
		return "TextColor3"
	elseif Instance:IsA("ScrollingFrame") then
		return "ScrollBarImageColor3"
	elseif Instance:IsA("UIStroke") then
		return "Color"
	end
	return ""
end

-- /////////// --
function lolalib:GetIcon(index)
	if type(index) ~= "string" or index:find("rbxassetid://") or #index == 0 then
		return index
	end
	
	local firstMatch = nil
	index = string.lower(index):gsub("lucide", ""):gsub("-", "")
	
	for Name, Icon in self.Icons do
		Name = Name:gsub("lucide", ""):gsub("-", "")
		if Name == index then
			return Icon
		elseif not firstMatch and Name:find(index, 1, true) then
			firstMatch = Icon
		end
	end
	
	return firstMatch or index
end

function lolalib:SetTheme(NewTheme)
	if not VerifyTheme(NewTheme) then return end
	
	lolalib.Save.Theme = NewTheme
	SaveJson("Lola Hub.json", lolalib.Save)
	Theme = lolalib.Themes[NewTheme]
	
	Connection:FireConnection("ThemeChanged", NewTheme)
	table.foreach(lolalib.Instances, function(_,Val)
		if Val.Type == "Gradient" then
			Val.Instance.Color = Theme["Color Hub 1"]
		elseif Val.Type == "Frame" then
			Val.Instance.BackgroundColor3 = Theme["Color Hub 2"]
		elseif Val.Type == "Stroke" then
			Val.Instance[GetColor(Val.Instance)] = Theme["Color Stroke"]
		elseif Val.Type == "Theme" then
			Val.Instance[GetColor(Val.Instance)] = Theme["Color Theme"]
		elseif Val.Type == "Text" then
			Val.Instance[GetColor(Val.Instance)] = Theme["Color Text"]
		elseif Val.Type == "DarkText" then
			Val.Instance[GetColor(Val.Instance)] = Theme["Color Dark Text"]
		elseif Val.Type == "ScrollBar" then
			Val.Instance[GetColor(Val.Instance)] = Theme["Color Theme"]
		end
	end)
end

function lolalib:SetScale(NewScale)
	NewScale = ViewportSize.Y / math.clamp(NewScale, 300, 2000)
	UIScale, ScreenGui.Scale.Scale = NewScale, NewScale
end

function lolalib:MakeWindow(Configs)
	local WTitle = Configs[1] or Configs.Name or Configs.Title or "Lola Hub"
	local WMiniText = Configs[2] or Configs.SubTitle or "by Lola"
	
	Settings.ScriptFile = Configs[3] or Configs.SaveFolder or false
	
	local function LoadFile()
		local File = Settings.ScriptFile
		if type(File) ~= "string" then return end
		if not readfile or not isfile then return end
		local s, r = pcall(isfile, File)
		
		if s and r then
			local s, _Flags = pcall(readfile, File)
			
			if s and type(_Flags) == "string" then
				local s,r = pcall(function() return HttpService:JSONDecode(_Flags) end)
				Flags = s and r or {}
			end
		end
	end;LoadFile()
	
	local UISizeX, UISizeY = unpack(lolalib.Save.UISize)
	-- A arte tem proporcao panoramica; a coluna lateral ocupa 23,9%.
	-- Corrige dimensoes antigas/incompletas e mantem o separador alinhado.
	UISizeX = math.clamp(tonumber(UISizeX) or 1400, 1100, 1400)
	UISizeY = math.clamp(tonumber(UISizeY) or 788, 620, 788)
	lolalib.Save.UISize = {UISizeX, UISizeY}
	lolalib.Save.TabSize = math.floor(UISizeX * 0.835 * 0.27)
	local MainFrame = InsertTheme(Create("ImageButton", ScreenGui, {
		Size = UDim2.fromOffset(UISizeX, UISizeY),
		AnchorPoint = Vector2.new(0.5, 0.5),
		-- UIScale esta no ScreenGui inteiro. Compensa a escala na posicao
		-- para manter o centro real da janela no centro da tela (sem puxar
		-- o painel para cima/esquerda em resolucoes menores).
		Position = UDim2.fromOffset(ViewportSize.X / (2 * UIScale), ViewportSize.Y / (2 * UIScale)),
		BackgroundColor3 = Color3.fromRGB(7, 3, 15),
		BackgroundTransparency = 0,
		AutoButtonColor = false,
		Name = "Hub"
	}), "Main")
	MainFrame.ClipsDescendants = true
	MainFrame.BackgroundTransparency = 1
	local PanelArtwork = Instance.new("ImageLabel")
	PanelArtwork.Name = "LolaHubArtwork"
	PanelArtwork.BackgroundTransparency = 1
	PanelArtwork.BorderSizePixel = 0
	PanelArtwork.Size = UDim2.fromScale(1, 1)
	PanelArtwork.Position = UDim2.fromScale(0, 0)
	PanelArtwork.ScaleType = Enum.ScaleType.Stretch
	PanelArtwork.Image = (LOLA_PANEL_IMAGE_ID ~= "COLOQUE_O_ID_DA_IMAGEM_AQUI") and ("rbxassetid://" .. LOLA_PANEL_IMAGE_ID) or ""
	PanelArtwork.ImageTransparency = 0
	PanelArtwork.ZIndex = 0
	PanelArtwork.Parent = MainFrame
	-- Preload para detectar ID incorreto, imagem privada ou asset sem permissao.
	task.spawn(function()
		local loaded, loadError = pcall(function()
			ContentProvider:PreloadAsync({PanelArtwork})
		end)
		if not loaded then
			warn("[Lola Hub] Nao foi possivel carregar a arte. Confira o ID e as permissoes da imagem: " .. tostring(loadError))
		elseif not PanelArtwork.IsLoaded then
			warn("[Lola Hub] A imagem nao carregou. Verifique se o ID " .. tostring(LOLA_PANEL_IMAGE_ID) .. " e de uma imagem/decal publicado, aprovado e permitido para esta experiencia.")
		else
			print("[Lola Hub] Arte do painel carregada com sucesso.")
		end
	end)
	MakeDrag(MainFrame)

	-- Contorno neon com pulso discreto; respeita a paleta e nao interfere nos controles.
	local PremiumOutline = Instance.new("UIStroke")
	PremiumOutline.Name = "LolaPremiumOutline"
	PremiumOutline.Color = Color3.fromRGB(190, 45, 255)
	PremiumOutline.Thickness = 1.8
	PremiumOutline.Transparency = 0.12
	PremiumOutline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	PremiumOutline.Parent = MainFrame
	local OutlinePulse = TweenService:Create(PremiumOutline, TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Transparency = 0.38, Thickness = 2.5})
	OutlinePulse:Play()
	
	local MainCorner = Make("Corner", MainFrame, UDim.new(0, 16))
	-- Acabamento sazonal: flocos decorativos nos cantos, sem bloquear cliques.
	local HolidayTrim = Instance.new("Frame")
	HolidayTrim.Name = "WinterRoyaleSnowTrim"
	HolidayTrim.BackgroundTransparency = 1
	HolidayTrim.Size = UDim2.fromScale(1, 1)
	HolidayTrim.ZIndex = 18
	HolidayTrim.Active = false
	HolidayTrim.Parent = MainFrame
	for i, spec in ipairs({
		{"❄", 0.025, 0.08, 20}, {"✦", 0.94, 0.08, 15},
		{"❅", 0.035, 0.91, 17}, {"✧", 0.95, 0.89, 16}
	}) do
		local flake = Instance.new("TextLabel")
		flake.Name = "HolidayFlake" .. i
		flake.BackgroundTransparency = 1
		flake.Position = UDim2.fromScale(spec[2], spec[3])
		flake.Size = UDim2.fromOffset(26, 26)
		flake.Text = spec[1]
		flake.TextSize = spec[4]
		flake.Font = Enum.Font.GothamBold
		flake.TextColor3 = (i % 2 == 0) and Color3.fromRGB(220, 177, 105) or Color3.fromRGB(220, 239, 231)
		flake.TextTransparency = 0.18
		flake.ZIndex = 18
		flake.Active = false
		flake.Parent = HolidayTrim
	end
	local MainScale = Instance.new("UIScale")
	MainScale.Scale = 0.965
	MainScale.Parent = MainFrame
	TweenService:Create(MainScale, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	
	-- Camada de layout do painel: usa um Frame do mesmo tamanho da moldura
	-- para que todos os menus, botoes e paginas sejam posicionados dentro da arte.
	-- Um Folder nao possui dimensoes proprias para servir de referencia aos filhos
	-- que usam UDim2 em escala; isso podia deixar partes do painel desalinhadas.
	local Components = Create("Frame", MainFrame, {
		Name = "Components",
		-- Area util da arte: a imagem tem margem transparente/externa ao redor
		-- da moldura. Todos os controles ficam dentro do retangulo roxo interno.
		Size = UDim2.fromScale(0.835, 0.835),
		Position = UDim2.fromScale(0.082, 0.105),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true
	})
	
	local DropdownHolder = Create("Folder", ScreenGui, {
		Name = "Dropdown"
	})
	
	local TopBar = Create("Frame", Components, {
		-- Cabeçalho contido na faixa superior da moldura interna.
		Size = UDim2.new(1, 0, 0, 76),
		BackgroundTransparency = 1,
		Name = "Top Bar"
	})
	
	local Title = InsertTheme(Create("TextLabel", TopBar, {
		Position = UDim2.new(0, 15, 0.5),
		AnchorPoint = Vector2.new(0, 0.5),
		AutomaticSize = "XY",
		Text = WTitle,
		TextXAlignment = "Left",
		TextSize = 20,
		TextColor3 = Color3.fromRGB(244, 232, 255),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Name = "Title"
	}, {
		InsertTheme(Create("TextLabel", {
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = "X",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(1, 5, 0.9),
			Text = WMiniText,
			TextColor3 = Theme["Color Dark Text"],
			BackgroundTransparency = 1,
			TextXAlignment = "Left",
			TextYAlignment = "Bottom",
			TextSize = 10,
			Font = Enum.Font.Gotham,
			Name = "SubTitle"
		}), "DarkText")
	}), "Text")
	
	Title.Visible = false

	local MainScroll = InsertTheme(Create("ScrollingFrame", Components, {
		Size = UDim2.new(0, lolalib.Save.TabSize, 1, -TopBar.Size.Y.Offset),
		ScrollBarImageColor3 = Theme["Color Theme"],
		Position = UDim2.new(0, 0, 1, 0),
		AnchorPoint = Vector2.new(0, 1),
		ScrollBarThickness = 1.5,
		BackgroundTransparency = 1,
		ScrollBarImageTransparency = 0.2,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = "Y",
		ScrollingDirection = "Y",
		BorderSizePixel = 0,
		Name = "Tab Scroll",
		ClipsDescendants = true,
		BackgroundColor3 = Color3.fromRGB(8, 3, 18)
	}, {
		Create("UIPadding", {
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 10)
		}), Create("UIListLayout", {
			Padding = UDim.new(0, 8)
		})
	}), "ScrollBar")
	

    local SideBrand = Create("Frame", MainScroll, {
        Name = "Lola Sidebar Brand",
        Size = UDim2.new(1, 0, 0, 126),
        BackgroundColor3 = Color3.fromRGB(11, 7, 20),
        BackgroundTransparency = 0.08,
        LayoutOrder = -100
    })
    Make("Corner", SideBrand, UDim.new(0, 12))
    Make("Stroke", SideBrand, {Color = Color3.fromRGB(155, 30, 230), Transparency = 0.18, Thickness = 1.2})
    SideBrand.BackgroundTransparency = 1
    SideBrand.Size = UDim2.new(1, 0, 0, 178)
    local BrandMark = Create("TextLabel", SideBrand, {
        Size = UDim2.new(1, 0, 0, 42),
        Position = UDim2.fromOffset(0, 5),
        BackgroundTransparency = 1,
        Text = "❄",
        TextColor3 = Color3.fromRGB(196, 58, 255),
        TextSize = 34,
        Font = Enum.Font.GothamBold
    })
    local BrandTitle = Create("TextLabel", SideBrand, {
        Size = UDim2.new(1, -8, 0, 30),
        Position = UDim2.fromOffset(4, 51),
        BackgroundTransparency = 1,
        Text = "LOLA  WINTER",
        TextColor3 = Color3.fromRGB(250, 241, 220),
        TextSize = 21,
        Font = Enum.Font.GothamBlack
    })
    local BrandSubtitle = Create("TextLabel", SideBrand, {
        Size = UDim2.new(1, -8, 0, 18),
        Position = UDim2.fromOffset(4, 84),
        BackgroundTransparency = 1,
        Text = "HOLIDAY ROYALE  •  PREMIUM",
        TextColor3 = Color3.fromRGB(174, 142, 198),
        TextSize = 9,
        Font = Enum.Font.GothamMedium
    })
    BrandMark.Visible = false
    BrandTitle.Visible = false
    BrandSubtitle.Visible = false

	local Containers = Create("Frame", Components, {
		Size = UDim2.new(1, -MainScroll.Size.X.Offset, 1, -TopBar.Size.Y.Offset),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Name = "Containers"
	})
	
	local ControlSize1, ControlSize2 = MakeDrag(Create("ImageButton", MainFrame, {
		Size = UDim2.new(0, 35, 0, 35),
		Position = MainFrame.Size,
		Active = true,
		AnchorPoint = Vector2.new(0.8, 0.8),
		BackgroundTransparency = 1,
		Name = "Control Hub Size"
	})), MakeDrag(Create("ImageButton", MainFrame, {
		Size = UDim2.new(0, 20, 1, -30),
		Position = UDim2.new(0, MainScroll.Size.X.Offset, 1, 0),
		AnchorPoint = Vector2.new(0.5, 1),
		Active = true,
		BackgroundTransparency = 1,
		Name = "Control Tab Size"
	}))
	
	local function ControlSize()
		local Pos1, Pos2 = ControlSize1.Position, ControlSize2.Position
		ControlSize1.Position = UDim2.fromOffset(math.clamp(Pos1.X.Offset, 1100, 1400), math.clamp(Pos1.Y.Offset, 620, 788))
		ControlSize2.Position = UDim2.new(0, math.clamp(Pos2.X.Offset, 230, math.floor(MainFrame.Size.X.Offset * 0.835 * 0.32)), 1, 0)
		
		MainScroll.Size = UDim2.new(0, ControlSize2.Position.X.Offset, 1, -TopBar.Size.Y.Offset)
		Containers.Size = UDim2.new(1, -MainScroll.Size.X.Offset, 1, -TopBar.Size.Y.Offset)
		MainFrame.Size = ControlSize1.Position
	end
	
	ControlSize1:GetPropertyChangedSignal("Position"):Connect(ControlSize)
	ControlSize2:GetPropertyChangedSignal("Position"):Connect(ControlSize)
	
	ConnectSave(ControlSize1, function()
		if not Minimized then
			lolalib.Save.UISize = {MainFrame.Size.X.Offset, MainFrame.Size.Y.Offset}
			SaveJson("Lola Hub.json", lolalib.Save)
		end
	end)
	
	ConnectSave(ControlSize2, function()
		lolalib.Save.TabSize = MainScroll.Size.X.Offset
		SaveJson("Lola Hub.json", lolalib.Save)
	end)
	
	local ButtonsFolder = Create("Folder", TopBar, {
		Name = "Buttons"
	})
	
	local CloseButton = Create("ImageButton", {
		Size = UDim2.new(0, 14, 0, 14),
		Position = UDim2.new(1, -10, 0.5),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 1,
		Image = "rbxassetid://10747384394",
		AutoButtonColor = false,
		Name = "Close"
	})
	
	local MinimizeButton = SetProps(CloseButton:Clone(), {
		Position = UDim2.new(1, -35, 0.5),
		Image = "rbxassetid://10734896206",
		Name = "Minimize"
	})
	
	SetChildren(ButtonsFolder, {
		CloseButton,
		MinimizeButton
	})
	
	local Minimized, SaveSize, WaitClick
	local Window, FirstTab = {}, false
	function Window:CloseBtn()
		local Dialog = Window:Dialog({
			Title = "Close",
			Text = "You Want Close Ui?",
			Options = {
				{"Confirm", function()
					ScreenGui:Destroy()
				end},
				{"Cancel"}
			}
		})
	end
	function Window:MinimizeBtn()
		if WaitClick then return end
		WaitClick = true
		
		if Minimized then
			MinimizeButton.Image = "rbxassetid://10734896206"
			CreateTween({MainFrame, "Size", SaveSize, 0.25, true})
			ControlSize1.Visible = true
			ControlSize2.Visible = true
			Minimized = false
		else
			MinimizeButton.Image = "rbxassetid://10734924532"
			SaveSize = MainFrame.Size
			ControlSize1.Visible = false
			ControlSize2.Visible = false
			CreateTween({MainFrame, "Size", UDim2.fromOffset(MainFrame.Size.X.Offset, 28), 0.25, true})
			Minimized = true
		end
		
		WaitClick = false
	end
	function Window:Minimize()
		MainFrame.Visible = not MainFrame.Visible
	end
	function Window:AddMinimizeButton(Configs)
		local Button = MakeDrag(Create("ImageButton", ScreenGui, {
			Size = UDim2.fromOffset(35, 35),
			Position = UDim2.fromScale(0.15, 0.15),
			BackgroundTransparency = 1,
			BackgroundColor3 = Theme["Color Hub 2"],
			AutoButtonColor = false
		}))
		
		local Stroke, Corner
		if Configs.Corner then
			Corner = Make("Corner", Button)
			SetProps(Corner, Configs.Corner)
		end
		if Configs.Stroke then
			Stroke = Make("Stroke", Button)
			SetProps(Stroke, Configs.Corner)
		end
		
		SetProps(Button, Configs.Button)
		Button.Activated:Connect(Window.Minimize)
		
		return {
			Stroke = Stroke,
			Corner = Corner,
			Button = Button
		}
	end
	function Window:Set(Val1, Val2)
		if type(Val1) == "string" and type(Val2) == "string" then
			Title.Text = Val1
			Title.SubTitle.Text = Val2
		elseif type(Val1) == "string" then
			Title.Text = Val1
		end
	end
	function Window:Dialog(Configs)
		if MainFrame:FindFirstChild("Dialog") then return end
		if Minimized then
			Window:MinimizeBtn()
		end
		
		local DTitle = Configs[1] or Configs.Title or "Dialog"
		local DText = Configs[2] or Configs.Text or "This is a Dialog"
		local DOptions = Configs[3] or Configs.Options or {}
		
		local Frame = Create("Frame", {
			Active = true,
			Size = UDim2.fromOffset(250 * 1.08, 150 * 1.08),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5)
		}, {
			InsertTheme(Create("TextLabel", {
				Font = Enum.Font.GothamBold,
				Size = UDim2.new(1, 0, 0, 20),
				Text = DTitle,
				TextXAlignment = "Left",
				TextColor3 = Theme["Color Text"],
				TextSize = 15,
				Position = UDim2.fromOffset(15, 5),
				BackgroundTransparency = 1
			}), "Text"),
			InsertTheme(Create("TextLabel", {
				Font = Enum.Font.GothamMedium,
				Size = UDim2.new(1, -25),
				AutomaticSize = "Y",
				Text = DText,
				TextXAlignment = "Left",
				TextColor3 = Theme["Color Dark Text"],
				TextSize = 12,
				Position = UDim2.fromOffset(15, 25),
				BackgroundTransparency = 1,
				TextWrapped = true
			}), "DarkText")
		})Make("Gradient", Frame, {Rotation = 270})Make("Corner", Frame)
		
		local ButtonsHolder = Create("Frame", Frame, {
			Size = UDim2.fromScale(1, 0.35),
			Position = UDim2.fromScale(0, 1),
			AnchorPoint = Vector2.new(0, 1),
			BackgroundColor3 = Theme["Color Hub 2"],
			BackgroundTransparency = 1
		}, {
			Create("UIListLayout", {
				Padding = UDim.new(0, 10),
				VerticalAlignment = "Center",
				FillDirection = "Horizontal",
				HorizontalAlignment = "Center"
			})
		})
		
		local Screen = InsertTheme(Create("Frame", MainFrame, {
			BackgroundTransparency = 0.6,
			Active = true,
			BackgroundColor3 = Theme["Color Hub 2"],
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Theme["Color Stroke"],
			Name = "Dialog"
		}), "Stroke")
		
		MainCorner:Clone().Parent = Screen
		Frame.Parent = Screen
		CreateTween({Frame, "Size", UDim2.fromOffset(250, 150), 0.2})
		CreateTween({Frame, "Transparency", 0, 0.15})
		CreateTween({Screen, "Transparency", 0.3, 0.15})
		
		local ButtonCount, Dialog = 1, {}
		function Dialog:Button(Configs)
			local Name = Configs[1] or Configs.Name or Configs.Title or ""
			local Callback = Configs[2] or Configs.Callback or function()end
			
			ButtonCount = ButtonCount + 1
			local Button = Make("Button", ButtonsHolder)
			Make("Corner", Button)
			SetProps(Button, {
				Text = Name,
				Font = Enum.Font.GothamBold,
				TextColor3 = Theme["Color Text"],
				TextSize = 12
			})
			
			for _,Button in pairs(ButtonsHolder:GetChildren()) do
				if Button:IsA("TextButton") then
					Button.Size = UDim2.new(1 / ButtonCount, -(((ButtonCount - 1) * 20) / ButtonCount), 0, 32) -- Fluent Library :)
				end
			end
			Button.Activated:Connect(Dialog.Close)
			Button.Activated:Connect(Callback)
		end
		function Dialog:Close()
			CreateTween({Frame, "Size", UDim2.fromOffset(250 * 1.08, 150 * 1.08), 0.2})
			CreateTween({Screen, "Transparency", 1, 0.15})
			CreateTween({Frame, "Transparency", 1, 0.15, true})
			Screen:Destroy()
		end
		table.foreach(DOptions, function(_,Button)
			Dialog:Button(Button)
		end)
		return Dialog
	end
	function Window:SelectTab(TabSelect)
		if type(TabSelect) == "number" then
			lolalib.Tabs[TabSelect].func:Enable()
		else
			for _,Tab in pairs(lolalib.Tabs) do
				if Tab.Cont == TabSelect.Cont then
					Tab.func:Enable()
				end
			end
		end
	end
	
	-- A arte da imagem ja desenha o X no topo; este botao transparente torna o X funcional.
    CloseButton.Visible = false
    MinimizeButton.Visible = false
    local ArtworkClose = Instance.new("TextButton")
    ArtworkClose.Name = "LolaArtworkClose"
    ArtworkClose.Text = ""
    ArtworkClose.BackgroundTransparency = 1
    ArtworkClose.BorderSizePixel = 0
    ArtworkClose.Size = UDim2.fromOffset(64, 64)
    ArtworkClose.Position = UDim2.new(0.88, -32, 0.14, -32)
    ArtworkClose.ZIndex = 20
    ArtworkClose.Parent = MainFrame
    ArtworkClose.Activated:Connect(function() Window:CloseBtn() end)

	local ContainerList = {}
	function Window:MakeTab(paste, Configs)
		if type(paste) == "table" then Configs = paste end
		local TName = Configs[1] or Configs.Title or "Tab!"
		local TIcon = Configs[2] or Configs.Icon or ""
		
		TIcon = lolalib:GetIcon(TIcon)
		if not TIcon:find("rbxassetid://") or TIcon:gsub("rbxassetid://", ""):len() < 6 then
			TIcon = false
		end
		
		local TabSelect = Make("Button", MainScroll, {
			Size = UDim2.new(1, 0, 0, 46)
		})Make("Corner", TabSelect)
		
		local LabelTitle = InsertTheme(Create("TextLabel", TabSelect, {
			Size = UDim2.new(1, TIcon and -25 or -15, 1),
			Position = UDim2.fromOffset(TIcon and 25 or 15),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium,
			Text = TName,
			TextColor3 = Theme["Color Text"],
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTransparency = (FirstTab and 0.3) or 0,
			TextTruncate = "AtEnd"
		}), "Text")
		
		local LabelIcon = InsertTheme(Create("ImageLabel", TabSelect, {
			Position = UDim2.new(0, 8, 0.5),
			Size = UDim2.new(0, 17, 0, 17),
			AnchorPoint = Vector2.new(0, 0.5),
			Image = TIcon or "",
			BackgroundTransparency = 1,
			ImageTransparency = (FirstTab and 0.3) or 0
		}), "Text")
		
		local Selected = InsertTheme(Create("Frame", TabSelect, {
			Size = FirstTab and UDim2.new(0, 4, 0, 4) or UDim2.new(0, 4, 0, 13),
			Position = UDim2.new(0, 1, 0.5),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = Theme["Color Theme"],
			BackgroundTransparency = FirstTab and 1 or 0
		}), "Theme")Make("Corner", Selected, UDim.new(0.5, 0))
		
		local Container = InsertTheme(Create("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0),
			Position = UDim2.new(0, 0, 1),
			AnchorPoint = Vector2.new(0, 1),
			ScrollBarThickness = 1.5,
			BackgroundTransparency = 1,
			ScrollBarImageTransparency = 0.2,
			ScrollBarImageColor3 = Theme["Color Theme"],
			AutomaticCanvasSize = "Y",
			ScrollingDirection = "Y",
			BorderSizePixel = 0,
			CanvasSize = UDim2.new(),
			Name = ("Container %i [ %s ]"):format(#ContainerList + 1, TName)
		}, {
			Create("UIPadding", {
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
				PaddingTop = UDim.new(0, 10),
				PaddingBottom = UDim.new(0, 10)
			}), Create("UIListLayout", {
				Padding = UDim.new(0, 8)
			})
		}), "ScrollBar")
		
		table.insert(ContainerList, Container)
		
		if not FirstTab then Container.Parent = Containers end
		
		local function Tabs()
			if Container.Parent then return end
			for _,Frame in pairs(ContainerList) do
				if Frame:IsA("ScrollingFrame") and Frame ~= Container then
					Frame.Parent = nil
				end
			end
			Container.Parent = Containers
			Container.Size = UDim2.new(1, 0, 1, 150)
			table.foreach(lolalib.Tabs, function(_,Tab)
				if Tab.Cont ~= Container then
					Tab.func:Disable()
				end
			end)
			CreateTween({Container, "Size", UDim2.new(1, 0, 1, 0), 0.3})
			CreateTween({LabelTitle, "TextTransparency", 0, 0.35})
			CreateTween({LabelIcon, "ImageTransparency", 0, 0.35})
			CreateTween({Selected, "Size", UDim2.new(0, 4, 0, 13), 0.35})
			CreateTween({Selected, "BackgroundTransparency", 0, 0.35})
		end
		TabSelect.Activated:Connect(Tabs)
		
		FirstTab = true
		local Tab = {}
		table.insert(lolalib.Tabs, {TabInfo = {Name = TName, Icon = TIcon}, func = Tab, Cont = Container})
		Tab.Cont = Container
		
		function Tab:Disable()
			Container.Parent = nil
			CreateTween({LabelTitle, "TextTransparency", 0.3, 0.35})
			CreateTween({LabelIcon, "ImageTransparency", 0.3, 0.35})
			CreateTween({Selected, "Size", UDim2.new(0, 4, 0, 4), 0.35})
			CreateTween({Selected, "BackgroundTransparency", 1, 0.35})
		end
		function Tab:Enable()
			Tabs()
		end
		function Tab:Visible(Bool)
			Funcs:ToggleVisible(TabSelect, Bool)
			Funcs:ToggleParent(Container, Bool, Containers)
		end
		function Tab:Destroy() TabSelect:Destroy() Container:Destroy() end
		
		function Tab:AddSection(Configs)
			local SectionName = type(Configs) == "string" and Configs or Configs[1] or Configs.Name or Configs.Title or Configs.Section
			
			local SectionFrame = Create("Frame", Container, {
				Size = UDim2.new(1, 0, 0, 26),
				BackgroundTransparency = 1,
				Name = "Option"
			})
			
			local SectionLabel = InsertTheme(Create("TextLabel", SectionFrame, {
				Font = Enum.Font.GothamBold,
				Text = SectionName,
				TextColor3 = Theme["Color Text"],
				Size = UDim2.new(1, -25, 1, 0),
				Position = UDim2.new(0, 5),
				BackgroundTransparency = 1,
				TextTruncate = "AtEnd",
				TextSize = 16,
				TextXAlignment = "Left"
			}), "Text")
			
			local Section = {}
			table.insert(lolalib.Options, {type = "Section", Name = SectionName, func = Section})
			function Section:Visible(Bool)
				if Bool == nil then SectionFrame.Visible = not SectionFrame.Visible return end
				SectionFrame.Visible = Bool
			end
			function Section:Destroy()
				SectionFrame:Destroy()
			end
			function Section:Set(New)
				if New then
					SectionLabel.Text = GetStr(New)
				end
			end
			return Section
		end
		function Tab:AddParagraph(Configs)
			local PName = Configs[1] or Configs.Title or "Paragraph"
			local PDesc = Configs[2] or Configs.Text or ""
			
			local Frame, LabelFunc = ButtonFrame(Container, PName, PDesc, UDim2.new(1, -20))
			
			local Paragraph = {}
			function Paragraph:Visible(...) Funcs:ToggleVisible(Frame, ...) end
			function Paragraph:Destroy() Frame:Destroy() end
			function Paragraph:SetTitle(Val)
				LabelFunc:SetTitle(GetStr(Val))
			end
			function Paragraph:SetDesc(Val)
				LabelFunc:SetDesc(GetStr(Val))
			end
			function Paragraph:Set(Val1, Val2)
				if Val1 and Val2 then
					LabelFunc:SetTitle(GetStr(Val1))
					LabelFunc:SetDesc(GetStr(Val2))
				elseif Val1 then
					LabelFunc:SetDesc(GetStr(Val1))
				end
			end
			return Paragraph
		end
		function Tab:AddButton(Configs)
			local BName = Configs[1] or Configs.Name or Configs.Title or "Button!"
			local BDescription = Configs.Desc or Configs.Description or ""
			local Callback = Funcs:GetCallback(Configs, 2)
			
			local FButton, LabelFunc = ButtonFrame(Container, BName, BDescription, UDim2.new(1, -20))
			
			local ButtonIcon = Create("ImageLabel", FButton, {
				Size = UDim2.new(0, 14, 0, 14),
				Position = UDim2.new(1, -10, 0.5),
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundTransparency = 1,
				Image = "rbxassetid://10709791437"
			})
			
			FButton.Activated:Connect(function()
				Funcs:FireCallback(Callback)
			end)
			
			local Button = {}
			function Button:Visible(...) Funcs:ToggleVisible(FButton, ...) end
			function Button:Destroy() FButton:Destroy() end
			function Button:Callback(...) Funcs:InsertCallback(Callback, ...) end
			function Button:Set(Val1, Val2)
				if type(Val1) == "string" and type(Val2) == "string" then
					LabelFunc:SetTitle(Val1)
					LabelFunc:SetDesc(Val2)
				elseif type(Val1) == "string" then
					LabelFunc:SetTitle(Val1)
				elseif type(Val1) == "function" then
					Callback = Val1
				end
			end
			return Button
		end
		function Tab:AddToggle(Configs)
			local TName = Configs[1] or Configs.Name or Configs.Title or "Toggle"
			local TDesc = Configs.Desc or Configs.Description or ""
			local Callback = Funcs:GetCallback(Configs, 3)
			local Flag = Configs[4] or Configs.Flag or false
			local Default = Configs[2] or Configs.Default or false
			if CheckFlag(Flag) then Default = GetFlag(Flag) end
			
			local Button, LabelFunc = ButtonFrame(Container, TName, TDesc, UDim2.new(1, -38))
			
			local ToggleHolder = InsertTheme(Create("Frame", Button, {
				Size = UDim2.new(0, 35, 0, 18),
				Position = UDim2.new(1, -10, 0.5),
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = Theme["Color Stroke"]
			}), "Stroke")Make("Corner", ToggleHolder, UDim.new(0.5, 0))
			
			local Slider = Create("Frame", ToggleHolder, {
				BackgroundTransparency = 1,
				Size = UDim2.new(0.8, 0, 0.8, 0),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0.5, 0.5)
			})
			
			local Toggle = InsertTheme(Create("Frame", Slider, {
				Size = UDim2.new(0, 12, 0, 12),
				Position = UDim2.new(0, 0, 0.5),
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundColor3 = Theme["Color Theme"]
			}), "Theme")Make("Corner", Toggle, UDim.new(0.5, 0))
			
			local WaitClick
			local function SetToggle(Val)
				if WaitClick then return end
				
				WaitClick, Default = true, Val
				SetFlag(Flag, Default)
				Funcs:FireCallback(Callback, Default)
				if Default then
					CreateTween({Toggle, "Position", UDim2.new(1, 0, 0.5), 0.25})
					CreateTween({Toggle, "BackgroundTransparency", 0, 0.25})
					CreateTween({Toggle, "AnchorPoint", Vector2.new(1, 0.5), 0.25, Wait or false})
				else
					CreateTween({Toggle, "Position", UDim2.new(0, 0, 0.5), 0.25})
					CreateTween({Toggle, "BackgroundTransparency", 0.8, 0.25})
					CreateTween({Toggle, "AnchorPoint", Vector2.new(0, 0.5), 0.25, Wait or false})
				end
				WaitClick = false
			end;task.spawn(SetToggle, Default)
			
			Button.Activated:Connect(function()
				SetToggle(not Default)
			end)
			
			local Toggle = {}
			function Toggle:Visible(...) Funcs:ToggleVisible(Button, ...) end
			function Toggle:Destroy() Button:Destroy() end
			function Toggle:Callback(...) Funcs:InsertCallback(Callback, ...)() end
			function Toggle:Set(Val1, Val2)
				if type(Val1) == "string" and type(Val2) == "string" then
					LabelFunc:SetTitle(Val1)
					LabelFunc:SetDesc(Val2)
				elseif type(Val1) == "string" then
					LabelFunc:SetTitle(Val1, false, true)
				elseif type(Val1) == "boolean" then
					if WaitClick and Val2 then
						repeat task.wait() until not WaitClick
					end
					task.spawn(SetToggle, Val1)
				elseif type(Val1) == "function" then
					Callback = Val1
				end
			end
			return Toggle
		end
		function Tab:AddDropdown(Configs)
			local DName = Configs[1] or Configs.Name or Configs.Title or "Dropdown"
			local DDesc = Configs.Desc or Configs.Description or ""
			local DOptions = Configs[2] or Configs.Options or {}
			local OpDefault = Configs[3] or Configs.Default or {}
			local Flag = Configs[5] or Configs.Flag or false
			local DMultiSelect = Configs.MultiSelect or false
			local Callback = Funcs:GetCallback(Configs, 4)
			
			local Button, LabelFunc = ButtonFrame(Container, DName, DDesc, UDim2.new(1, -180))
			
			local SelectedFrame = InsertTheme(Create("Frame", Button, {
				Size = UDim2.new(0, 150, 0, 18),
				Position = UDim2.new(1, -10, 0.5),
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = Theme["Color Stroke"]
			}), "Stroke")Make("Corner", SelectedFrame, UDim.new(0, 4))
			
			local ActiveLabel = InsertTheme(Create("TextLabel", SelectedFrame, {
				Size = UDim2.new(0.85, 0, 0.85, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				BackgroundTransparency = 1,
				Font = Enum.Font.GothamBold,
				TextScaled = true,
				TextColor3 = Theme["Color Text"],
				Text = "..."
			}), "Text")
			
			local Arrow = Create("ImageLabel", SelectedFrame, {
				Size = UDim2.new(0, 15, 0, 15),
				Position = UDim2.new(0, -5, 0.5),
				AnchorPoint = Vector2.new(1, 0.5),
				Image = "rbxassetid://10709791523",
				BackgroundTransparency = 1
			})
			
			local NoClickFrame = Create("TextButton", DropdownHolder, {
				Name = "AntiClick",
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundTransparency = 1,
				Visible = false,
				Text = ""
			})
			
			local DropFrame = Create("Frame", NoClickFrame, {
				Size = UDim2.new(SelectedFrame.Size.X, 0, 0),
				BackgroundTransparency = 0.1,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				AnchorPoint = Vector2.new(0, 1),
				Name = "DropdownFrame",
				ClipsDescendants = true,
				Active = true
			})Make("Corner", DropFrame)Make("Stroke", DropFrame)Make("Gradient", DropFrame, {Rotation = 60})
			
			local ScrollFrame = InsertTheme(Create("ScrollingFrame", DropFrame, {
				ScrollBarImageColor3 = Theme["Color Theme"],
				Size = UDim2.new(1, 0, 1, 0),
				ScrollBarThickness = 1.5,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				CanvasSize = UDim2.new(),
				ScrollingDirection = "Y",
				AutomaticCanvasSize = "Y",
				Active = true
			}, {
				Create("UIPadding", {
					PaddingLeft = UDim.new(0, 8),
					PaddingRight = UDim.new(0, 8),
					PaddingTop = UDim.new(0, 5),
					PaddingBottom = UDim.new(0, 5)
				}), Create("UIListLayout", {
					Padding = UDim.new(0, 4)
				})
			}), "ScrollBar")
			
			local ScrollSize, WaitClick = 5
			local function Disable()
				WaitClick = true
				CreateTween({Arrow, "Rotation", 0, 0.2})
				CreateTween({DropFrame, "Size", UDim2.new(0, 152, 0, 0), 0.2, true})
				CreateTween({Arrow, "ImageColor3", Color3.fromRGB(255, 255, 255), 0.2})
				Arrow.Image = "rbxassetid://10709791523"
				NoClickFrame.Visible = false
				WaitClick = false
			end
			
			local function GetFrameSize()
				return UDim2.fromOffset(152, ScrollSize)
			end
			
			local function CalculateSize()
				local Count = 0
				for _,Frame in pairs(ScrollFrame:GetChildren()) do
					if Frame:IsA("Frame") or Frame.Name == "Option" then
						Count = Count + 1
					end
				end
				ScrollSize = (math.clamp(Count, 0, 10) * 25) + 10
				if NoClickFrame.Visible then
					NoClickFrame.Visible = true
					CreateTween({DropFrame, "Size", GetFrameSize(), 0.2, true})
				end
			end
			
			local function Minimize()
				if WaitClick then return end
				WaitClick = true
				if NoClickFrame.Visible then
					Arrow.Image = "rbxassetid://10709791523"
					CreateTween({Arrow, "ImageColor3", Color3.fromRGB(255, 255, 255), 0.2})
					CreateTween({DropFrame, "Size", UDim2.new(0, 152, 0, 0), 0.2, true})
					NoClickFrame.Visible = false
				else
					NoClickFrame.Visible = true
					Arrow.Image = "rbxassetid://10709790948"
					CreateTween({Arrow, "ImageColor3", Theme["Color Theme"], 0.2})
					CreateTween({DropFrame, "Size", GetFrameSize(), 0.2, true})
				end
				WaitClick = false
			end
			
			local function CalculatePos()
				local FramePos = SelectedFrame.AbsolutePosition
				local ScreenSize = ScreenGui.AbsoluteSize
				local ClampX = math.clamp((FramePos.X / UIScale), 0, ScreenSize.X / UIScale - DropFrame.Size.X.Offset)
				local ClampY = math.clamp((FramePos.Y / UIScale) , 0, ScreenSize.Y / UIScale)
				
				local NewPos = UDim2.fromOffset(ClampX, ClampY)
				local AnchorPoint = FramePos.Y > ScreenSize.Y / 1.4 and 1 or ScrollSize > 80 and 0.5 or 0
				DropFrame.AnchorPoint = Vector2.new(0, AnchorPoint)
				CreateTween({DropFrame, "Position", NewPos, 0.1})
			end
			
			local AddNewOptions, GetOptions, AddOption, RemoveOption, Selected do
				local Default = type(OpDefault) ~= "table" and {OpDefault} or OpDefault
				local MultiSelect = DMultiSelect
				local Options = {}
				Selected = MultiSelect and {} or CheckFlag(Flag) and GetFlag(Flag) or Default[1]
				
				if MultiSelect then
					for index, Value in pairs(CheckFlag(Flag) and GetFlag(Flag) or Default) do
						if type(index) == "string" and (DOptions[index] or table.find(DOptions, index)) then
							Selected[index] = Value
						elseif DOptions[Value] then
							Selected[Value] = true
						end
					end
				end
				
				local function CallbackSelected()
					SetFlag(Flag, MultiSelect and Selected or tostring(Selected))
					Funcs:FireCallback(Callback, Selected)
				end
				
				local function UpdateLabel()
					if MultiSelect then
						local list = {}
						for index, Value in pairs(Selected) do
							if Value then
								table.insert(list, index)
							end
						end
						ActiveLabel.Text = #list > 0 and table.concat(list, ", ") or "..."
					else
						ActiveLabel.Text = tostring(Selected or "...")
					end
				end
				
				local function UpdateSelected()
					if MultiSelect then
						for _,v in pairs(Options) do
							local nodes, Stats = v.nodes, v.Stats
							CreateTween({nodes[2], "BackgroundTransparency", Stats and 0 or 0.8, 0.35})
							CreateTween({nodes[2], "Size", Stats and UDim2.fromOffset(4, 12) or UDim2.fromOffset(4, 4), 0.35})
							CreateTween({nodes[3], "TextTransparency", Stats and 0 or 0.4, 0.35})
						end
					else
						for _,v in pairs(Options) do
							local Slt = v.Value == Selected
							local nodes = v.nodes
							CreateTween({nodes[2], "BackgroundTransparency", Slt and 0 or 1, 0.35})
							CreateTween({nodes[2], "Size", Slt and UDim2.fromOffset(4, 14) or UDim2.fromOffset(4, 4), 0.35})
							CreateTween({nodes[3], "TextTransparency", Slt and 0 or 0.4, 0.35})
						end
					end
					UpdateLabel()
				end
				
				local function Select(Option)
					if MultiSelect then
						Option.Stats = not Option.Stats
						Option.LastCB = tick()
						
						Selected[Option.Name] = Option.Stats
						CallbackSelected()
					else
						Option.LastCB = tick()
						
						Selected = Option.Value
						CallbackSelected()
					end
					UpdateSelected()
				end
				
				AddOption = function(index, Value)
					local Name = tostring(type(index) == "string" and index or Value)
					
					if Options[Name] then return end
					Options[Name] = {
						index = index,
						Value = Value,
						Name = Name,
						Stats = false,
						LastCB = 0
					}
					
					if MultiSelect then
						local Stats = Selected[Name]
						Selected[Name] = Stats or false
						Options[Name].Stats = Stats
					end
					
					local Button = Make("Button", ScrollFrame, {
						Name = "Option",
						Size = UDim2.new(1, 0, 0, 21),
						Position = UDim2.new(0, 0, 0.5),
						AnchorPoint = Vector2.new(0, 0.5)
					})Make("Corner", Button, UDim.new(0, 4))
					
					local IsSelected = InsertTheme(Create("Frame", Button, {
						Position = UDim2.new(0, 1, 0.5),
						Size = UDim2.new(0, 4, 0, 4),
						BackgroundColor3 = Theme["Color Theme"],
						BackgroundTransparency = 1,
						AnchorPoint = Vector2.new(0, 0.5)
					}), "Theme")Make("Corner", IsSelected, UDim.new(0.5, 0))
					
					local OptioneName = InsertTheme(Create("TextLabel", Button, {
						Size = UDim2.new(1, 0, 1),
						Position = UDim2.new(0, 10),
						Text = Name,
						TextColor3 = Theme["Color Text"],
						Font = Enum.Font.GothamBold,
						TextXAlignment = "Left",
						BackgroundTransparency = 1,
						TextTransparency = 0.4
					}), "Text")
					
					Button.Activated:Connect(function()
						Select(Options[Name])
					end)
					
					Options[Name].nodes = {Button, IsSelected, OptioneName}
				end
				
				RemoveOption = function(index, Value)
					local Name = tostring(type(index) == "string" and index or Value)
					if Options[Name] then
						if MultiSelect then Selected[Name] = nil else Selected = nil end
						Options[Name].nodes[1]:Destroy()
						table.clear(Options[Name])
						Options[Name] = nil
					end
				end
				
				GetOptions = function()
					return Options
				end
				
				AddNewOptions = function(List, Clear)
					if Clear then
						table.foreach(Options, RemoveOption)
					end
					table.foreach(List, AddOption)
					CallbackSelected()
					UpdateSelected()
				end
				
				table.foreach(DOptions, AddOption)
				CallbackSelected()
				UpdateSelected()
			end
			
			Button.Activated:Connect(Minimize)
			NoClickFrame.MouseButton1Down:Connect(Disable)
			NoClickFrame.MouseButton1Click:Connect(Disable)
			MainFrame:GetPropertyChangedSignal("Visible"):Connect(Disable)
			SelectedFrame:GetPropertyChangedSignal("AbsolutePosition"):Connect(CalculatePos)
			
			Button.Activated:Connect(CalculateSize)
			ScrollFrame.ChildAdded:Connect(CalculateSize)
			ScrollFrame.ChildRemoved:Connect(CalculateSize)
			CalculatePos()
			CalculateSize()
			
			local Dropdown = {}
			function Dropdown:Visible(...) Funcs:ToggleVisible(Button, ...) end
			function Dropdown:Destroy() Button:Destroy() end
			function Dropdown:Callback(...) Funcs:InsertCallback(Callback, ...)(Selected) end
			
			function Dropdown:Add(...)
				local NewOptions = {...}
				if type(NewOptions[1]) == "table" then
					table.foreach(Option, function(_,Name)
						AddOption(Name)
					end)
				else
					table.foreach(NewOptions, function(_,Name)
						AddOption(Name)
					end)
				end
			end
			function Dropdown:Remove(Option)
				for index, Value in pairs(GetOptions()) do
					if type(Option) == "number" and index == Option or Value.Name == "Option" then
						RemoveOption(index, Value.Value)
					end
				end
			end
			function Dropdown:Select(Option)
				if type(Option) == "string" then
					for _,Val in pairs(Options) do
						if Val.Name == Option then
							Val.Active()
						end
					end
				elseif type(Option) == "number" then
					for ind,Val in pairs(Options) do
						if ind == Option then
							Val.Active()
						end
					end
				end
			end
			function Dropdown:Set(Val1, Clear)
				if type(Val1) == "table" then
					AddNewOptions(Val1, not Clear)
				elseif type(Val1) == "function" then
					Callback = Val1
				end
			end
			return Dropdown
		end
		function Tab:AddSlider(Configs)
			local SName = Configs[1] or Configs.Name or Configs.Title or "Slider!"
			local SDesc = Configs.Desc or Configs.Description or ""
			local Min = Configs[2] or Configs.MinValue or Configs.Min or 10
			local Max = Configs[3] or Configs.MaxValue or Configs.Max or 100
			local Increase = Configs[4] or Configs.Increase or 1
			local Callback = Funcs:GetCallback(Configs, 6)
			local Flag = Configs[7] or Configs.Flag or false
			local Default = Configs[5] or Configs.Default or 25
			if CheckFlag(Flag) then Default = GetFlag(Flag) end
			Min, Max = Min / Increase, Max / Increase
			
			local Button, LabelFunc = ButtonFrame(Container, SName, SDesc, UDim2.new(1, -180))
			
			local SliderHolder = Create("TextButton", Button, {
				Size = UDim2.new(0.45, 0, 1),
				Position = UDim2.new(1),
				AnchorPoint = Vector2.new(1, 0),
				AutoButtonColor = false,
				Text = "",
				BackgroundTransparency = 1
			})
			
			local SliderBar = InsertTheme(Create("Frame", SliderHolder, {
				BackgroundColor3 = Theme["Color Stroke"],
				Size = UDim2.new(1, -20, 0, 6),
				Position = UDim2.new(0.5, 0, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5)
			}), "Stroke")Make("Corner", SliderBar)
			
			local Indicator = InsertTheme(Create("Frame", SliderBar, {
				BackgroundColor3 = Theme["Color Theme"],
				Size = UDim2.fromScale(0.3, 1),
				BorderSizePixel = 0
			}), "Theme")Make("Corner", Indicator)
			
			local SliderIcon = Create("Frame", SliderBar, {
				Size = UDim2.new(0, 6, 0, 12),
				BackgroundColor3 = Color3.fromRGB(220, 220, 220),
				Position = UDim2.fromScale(0.3, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 0.2
			})Make("Corner", SliderIcon)
			
			local LabelVal = InsertTheme(Create("TextLabel", SliderHolder, {
				Size = UDim2.new(0, 14, 0, 14),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(0, 0, 0.5),
				BackgroundTransparency = 1,
				TextColor3 = Theme["Color Text"],
				Font = Enum.Font.FredokaOne,
				TextSize = 12
			}), "Text")
			
			local UIScale = Create("UIScale", LabelVal)
			
			local BaseMousePos = Create("Frame", SliderBar, {
				Position = UDim2.new(0, 0, 0.5, 0),
				Visible = false
			})
			
			local function UpdateLabel(NewValue)
				local Number = tonumber(NewValue * Increase)
				Number = math.floor(Number * 100) / 100
				
				Default, LabelVal.Text = Number, tostring(Number)
				Funcs:FireCallback(Callback, Default)
			end
			
			local function ControlPos()
				local MousePos = Player:GetMouse()
				local APos = MousePos.X - BaseMousePos.AbsolutePosition.X
				local ConfigureDpiPos = APos / SliderBar.AbsoluteSize.X
				
				SliderIcon.Position = UDim2.new(math.clamp(ConfigureDpiPos, 0, 1), 0, 0.5, 0)
			end
			
			local function UpdateValues()
				Indicator.Size = UDim2.new(SliderIcon.Position.X.Scale, 0, 1, 0)
				local SliderPos = SliderIcon.Position.X.Scale
				local NewValue = math.floor(((SliderPos * Max) / Max) * (Max - Min) + Min)
				UpdateLabel(NewValue)
			end
			
			SliderHolder.MouseButton1Down:Connect(function()
				CreateTween({SliderIcon, "Transparency", 0, 0.3})
				Container.ScrollingEnabled = false
				while UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do task.wait()
					ControlPos()
				end
				CreateTween({SliderIcon, "Transparency", 0.2, 0.3})
				Container.ScrollingEnabled = true
				SetFlag(Flag, Default)
			end)
			
			LabelVal:GetPropertyChangedSignal("Text"):Connect(function()
				UIScale.Scale = 0.3
				CreateTween({UIScale, "Scale", 1.2, 0.1})
				CreateTween({LabelVal, "Rotation", math.random(-1, 1) * 5, 0.15, true})
				CreateTween({UIScale, "Scale", 1, 0.2})
				CreateTween({LabelVal, "Rotation", 0, 0.1})
			end)
			
			function SetSlider(NewValue)
				if type(NewValue) ~= "number" then return end
				
				local Min, Max = Min * Increase, Max * Increase
				
				local SliderPos = (NewValue - Min) / (Max - Min)
				
				SetFlag(Flag, NewValue)
				CreateTween({ SliderIcon, "Position", UDim2.fromScale(math.clamp(SliderPos, 0, 1), 0.5), 0.3, true })
			end;SetSlider(Default)
			
			SliderIcon:GetPropertyChangedSignal("Position"):Connect(UpdateValues)UpdateValues()
			
			local Slider = {}
			function Slider:Set(NewVal1, NewVal2)
				if NewVal1 and NewVal2 then
					LabelFunc:SetTitle(NewVal1)
					LabelFunc:SetDesc(NewVal2)
				elseif type(NewVal1) == "string" then
					LabelFunc:SetTitle(NewVal1)
				elseif type(NewVal1) == "function" then
					Callback = NewVal1
				elseif type(NewVal1) == "number" then
					SetSlider(NewVal1)
				end
			end
			function Slider:Callback(...) Funcs:InsertCallback(Callback, ...)(tonumber(Default)) end
			function Slider:Visible(...) Funcs:ToggleVisible(Button, ...) end
			function Slider:Destroy() Button:Destroy() end
			return Slider
		end
		function Tab:AddTextBox(Configs)
			local TName = Configs[1] or Configs.Name or Configs.Title or "Text Box"
			local TDesc = Configs.Desc or Configs.Description or ""
			local TDefault = Configs[2] or Configs.Default or ""
			local TPlaceholderText = Configs[5] or Configs.PlaceholderText or "Input"
			local TClearText = Configs[3] or Configs.ClearText or false
			local Callback = Funcs:GetCallback(Configs, 4)
			
			if type(TDefault) ~= "string" or TDefault:gsub(" ", ""):len() < 1 then
				TDefault = false
			end
			
			local Button, LabelFunc = ButtonFrame(Container, TName, TDesc, UDim2.new(1, -38))
			
			local SelectedFrame = InsertTheme(Create("Frame", Button, {
				Size = UDim2.new(0, 150, 0, 18),
				Position = UDim2.new(1, -10, 0.5),
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = Theme["Color Stroke"]
			}), "Stroke")Make("Corner", SelectedFrame, UDim.new(0, 4))
			
			local TextBoxInput = InsertTheme(Create("TextBox", SelectedFrame, {
				Size = UDim2.new(0.85, 0, 0.85, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				BackgroundTransparency = 1,
				Font = Enum.Font.GothamBold,
				TextScaled = true,
				TextColor3 = Theme["Color Text"],
				ClearTextOnFocus = TClearText,
				PlaceholderText = TPlaceholderText,
				Text = ""
			}), "Text")
			
			local Pencil = Create("ImageLabel", SelectedFrame, {
				Size = UDim2.new(0, 12, 0, 12),
				Position = UDim2.new(0, -5, 0.5),
				AnchorPoint = Vector2.new(1, 0.5),
				Image = "rbxassetid://15637081879",
				BackgroundTransparency = 1
			})
			
			local TextBox = {}
			local function Input()
				local Text = TextBoxInput.Text
				if Text:gsub(" ", ""):len() > 0 then
					if TextBox.OnChanging then Text = TextBox.OnChanging(Text) or Text end
					Funcs:FireCallback(Callback, Text)
					TextBoxInput.Text = Text
				end
			end
			
			TextBoxInput.FocusLost:Connect(Input)Input()
			
			TextBoxInput.FocusLost:Connect(function()
				CreateTween({Pencil, "ImageColor3", Color3.fromRGB(255, 255, 255), 0.2})
			end)
			TextBoxInput.Focused:Connect(function()
				CreateTween({Pencil, "ImageColor3", Theme["Color Theme"], 0.2})
			end)
			
			TextBox.OnChanging = false
			function TextBox:Visible(...) Funcs:ToggleVisible(Button, ...) end
			function TextBox:Destroy() Button:Destroy() end
			return TextBox
		end
		function Tab:AddDiscordInvite(Configs)
			local Title = Configs[1] or Configs.Name or Configs.Title or "Discord"
			local Desc = Configs.Desc or Configs.Description or ""
			local Logo = Configs[2] or Configs.Logo or ""
			local Invite = Configs[3] or Configs.Invite or ""
			
			local InviteHolder = Create("Frame", Container, {
				Size = UDim2.new(1, 0, 0, 80),
				Name = "Option",
				BackgroundTransparency = 1
			})
			
			local InviteLabel = Create("TextLabel", InviteHolder, {
				Size = UDim2.new(1, 0, 0, 15),
				Position = UDim2.new(0, 5),
				TextColor3 = Color3.fromRGB(40, 150, 255),
				Font = Enum.Font.GothamBold,
				TextXAlignment = "Left",
				BackgroundTransparency = 1,
				TextSize = 10,
				Text = Invite
			})
			
			local FrameHolder = InsertTheme(Create("Frame", InviteHolder, {
				Size = UDim2.new(1, 0, 0, 65),
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 0, 1),
				BackgroundColor3 = Theme["Color Hub 2"]
			}), "Frame")Make("Corner", FrameHolder)
			
			local ImageLabel = Create("ImageLabel", FrameHolder, {
				Size = UDim2.new(0, 30, 0, 30),
				Position = UDim2.new(0, 7, 0, 7),
				Image = Logo,
				BackgroundTransparency = 1
			})Make("Corner", ImageLabel, UDim.new(0, 4))Make("Stroke", ImageLabel)
			
			local LTitle = InsertTheme(Create("TextLabel", FrameHolder, {
				Size = UDim2.new(1, -52, 0, 15),
				Position = UDim2.new(0, 44, 0, 7),
				Font = Enum.Font.GothamBold,
				TextColor3 = Theme["Color Text"],
				TextXAlignment = "Left",
				BackgroundTransparency = 1,
				TextSize = 10,
				Text = Title
			}), "Text")
			
			local LDesc = InsertTheme(Create("TextLabel", FrameHolder, {
				Size = UDim2.new(1, -52, 0, 0),
				Position = UDim2.new(0, 44, 0, 22),
				TextWrapped = "Y",
				AutomaticSize = "Y",
				Font = Enum.Font.Gotham,
				TextColor3 = Theme["Color Dark Text"],
				TextXAlignment = "Left",
				BackgroundTransparency = 1,
				TextSize = 8,
				Text = Desc
			}), "DarkText")
			
			local JoinButton = Create("TextButton", FrameHolder, {
				Size = UDim2.new(1, -14, 0, 16),
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -7),
				Text = "Join",
				Font = Enum.Font.GothamBold,
				TextSize = 12,
				TextColor3 = Color3.fromRGB(220, 220, 220),
				BackgroundColor3 = Color3.fromRGB(50, 150, 50)
			})Make("Corner", JoinButton, UDim.new(0, 5))
			
			local ClickDelay
			JoinButton.Activated:Connect(function()
				setclipboard(Invite)
				if ClickDelay then return end
				
				ClickDelay = true
				SetProps(JoinButton, {
					Text = "Copied to Clipboard",
					BackgroundColor3 = Color3.fromRGB(100, 100, 100),
					TextColor3 = Color3.fromRGB(150, 150, 150)
				})task.wait(5)
				SetProps(JoinButton, {
					Text = "Join",
					BackgroundColor3 = Color3.fromRGB(50, 150, 50),
					TextColor3 = Color3.fromRGB(220, 220, 220)
				})ClickDelay = false
			end)
			
			local DiscordInvite = {}
			function DiscordInvite:Destroy() InviteHolder:Destroy() end
			function DiscordInvite:Visible(...) Funcs:ToggleVisible(InviteHolder, ...) end
			return DiscordInvite
		end
		return Tab
	end
	
	CloseButton.Activated:Connect(Window.CloseBtn)
	MinimizeButton.Activated:Connect(Window.MinimizeBtn)
	return Window
end

-- Inicializacao automatica da interface Lola Hub
local LolaWindow = lolalib:MakeWindow({
    Name = "LOLA HUB  •  WINTER ROYALE",
    SubTitle = "CHRISTMAS EDITION 3.0  •  PREMIUM"
})

local InicioTab = LolaWindow:MakeTab({
    Title = "Inicio",
    Icon = "home"
})

-- A página inicial premium é montada no final, depois que todos os módulos são criados.\n
-- Recursos adicionados ao Lola Hub (controles locais e recursos não destrutivos)
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Camera = Workspace.CurrentCamera

-- VEICULOS: selecionar carro, acompanhar com a camera e ajustar velocidade local.
local VehicleTab = LolaWindow:MakeTab({Title = "Veículos", Icon = "car"})
VehicleTab:AddSection({"Controles do veículo"})
local selectedVehicleName = nil
local vehicleNames = {}
local function refreshVehicles()
    table.clear(vehicleNames)
    local folder = Workspace:FindFirstChild("Vehicles")
    if folder then
        for _, vehicle in ipairs(folder:GetChildren()) do
            if vehicle:IsA("Model") then table.insert(vehicleNames, vehicle.Name) end
        end
    end
    table.sort(vehicleNames)
    return vehicleNames
end
local vehicleDropdown = VehicleTab:AddDropdown({
    Name = "Selecionar veículo", Options = refreshVehicles(), Default = "",
    Callback = function(value) selectedVehicleName = value end
})
VehicleTab:AddButton({Name = "Atualizar lista de veículos", Callback = function()
    vehicleDropdown:Set(refreshVehicles(), true)
end})
local oldCameraSubject, oldCameraType
VehicleTab:AddToggle({Name = "Acompanhar veículo com a câmera", Default = false, Callback = function(enabled)
    if enabled then
        local folder = Workspace:FindFirstChild("Vehicles")
        local vehicle = folder and selectedVehicleName and folder:FindFirstChild(selectedVehicleName)
        local seat = vehicle and vehicle:FindFirstChildWhichIsA("VehicleSeat", true)
        if not seat then warn("Selecione um veículo com assento.") return end
        oldCameraSubject, oldCameraType = Camera.CameraSubject, Camera.CameraType
        Camera.CameraSubject = seat
        Camera.CameraType = Enum.CameraType.Follow
    else
        Camera.CameraSubject = oldCameraSubject or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid"))
        Camera.CameraType = oldCameraType or Enum.CameraType.Custom
    end
end})
VehicleTab:AddTextBox({Name = "Velocidade do assento", PlaceholderText = "Ex.: 80", Callback = function(value)
    local speed = tonumber(value)
    local character = LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local seat = humanoid and humanoid.SeatPart
    if speed and speed >= 1 and speed <= 300 and seat and seat:IsA("VehicleSeat") then
        seat.MaxSpeed = speed
    else
        warn("Entre no veículo e informe uma velocidade entre 1 e 300.")
    end
end})

-- CASA: efeitos visuais somente no cliente, sem chamar RemoteEvents do jogo.
local HouseTab = LolaWindow:MakeTab({Title = "Casa", Icon = "home"})
HouseTab:AddSection({"Efeitos visuais locais"})
local houseRgbConnection
HouseTab:AddToggle({Name = "RGB na minha casa (só na minha tela)", Default = false, Callback = function(enabled)
    if houseRgbConnection then houseRgbConnection:Disconnect() houseRgbConnection = nil end
    if enabled then
        houseRgbConnection = RunService.RenderStepped:Connect(function()
            local lots = Workspace:FindFirstChild("001_Lots")
            local myHouse = lots and lots:FindFirstChild(LocalPlayer.Name .. "House")
            local model = myHouse and myHouse:FindFirstChild("HousePickedByPlayer")
            model = model and model:FindFirstChild("HouseModel")
            if model then
                local color = Color3.fromHSV((os.clock() * 0.15) % 1, 0.85, 1)
                for _, part in ipairs(model:GetDescendants()) do
                    if part:IsA("BasePart") then part.Color = color end
                end
            end
        end)
    end
end})
HouseTab:AddParagraph({Title = "Aviso", Text = "As alterações visuais desta aba aparecem apenas na sua tela. Não removem bloqueios nem alteram permissões do servidor."})

-- JOGADORES: lista e espectador local; não move nem afeta outros jogadores.
local PlayerTab = LolaWindow:MakeTab({Title = "Jogadores", Icon = "users"})
PlayerTab:AddSection({"Lista e câmera"})
local selectedPlayerName
local function getPlayerNames()
    local names = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then table.insert(names, player.Name) end
    end
    table.sort(names)
    return names
end
local playerDropdown = PlayerTab:AddDropdown({Name = "Selecionar jogador", Options = getPlayerNames(), Default = "", Callback = function(value)
    selectedPlayerName = value
end})
PlayerTab:AddButton({Name = "Atualizar lista de jogadores", Callback = function()
    playerDropdown:Set(getPlayerNames(), true)
end})
local spectating = false
local savedSubject, savedType
PlayerTab:AddToggle({Name = "Assistir jogador (câmera local)", Default = false, Callback = function(enabled)
    spectating = enabled
    if enabled then
        local target = selectedPlayerName and Players:FindFirstChild(selectedPlayerName)
        local targetHumanoid = target and target.Character and target.Character:FindFirstChildOfClass("Humanoid")
        if not targetHumanoid then spectating = false warn("Selecione um jogador que esteja no jogo.") return end
        savedSubject, savedType = Camera.CameraSubject, Camera.CameraType
        Camera.CameraSubject, Camera.CameraType = targetHumanoid, Enum.CameraType.Custom
    else
        local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        Camera.CameraSubject = savedSubject or humanoid
        Camera.CameraType = savedType or Enum.CameraType.Custom
    end
end})
Players.PlayerRemoving:Connect(function(player)
    if spectating and player.Name == selectedPlayerName then
        spectating = false
        Camera.CameraSubject = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        Camera.CameraType = Enum.CameraType.Custom
    end
end)

-- MUSICA: controles locais de audio; nao dispara RemoteEvents privados do jogo.
local MusicTab = LolaWindow:MakeTab({Title = "Música", Icon = "music"})
MusicTab:AddSection({"Player de música"})
local SoundService = game:GetService("SoundService")
local localSound
local musicVolume = 0.5
local musicLooped = false
local function stopLocalMusic()
    if localSound then
        localSound:Stop()
        localSound:Destroy()
        localSound = nil
    end
end
MusicTab:AddTextBox({Name = "ID da música", PlaceholderText = "Digite o ID do áudio e pressione Enter", Callback = function(value)
    local id = tostring(value):match("%d+")
    if not id then warn("ID inválido. Digite somente o número do áudio.") return end
    stopLocalMusic()
    localSound = Instance.new("Sound")
    localSound.Name = "LolaHubLocalMusic"
    localSound.SoundId = "rbxassetid://" .. id
    localSound.Volume = musicVolume
    localSound.Looped = musicLooped
    localSound.Parent = SoundService
    localSound:Play()
end})
MusicTab:AddSlider({Name = "Volume", Min = 0, Max = 100, Default = 50, Increase = 1, Callback = function(value)
    musicVolume = math.clamp(tonumber(value) or 50, 0, 100) / 100
    if localSound then localSound.Volume = musicVolume end
end})
MusicTab:AddToggle({Name = "Repetir música", Default = false, Callback = function(enabled)
    musicLooped = enabled
    if localSound then localSound.Looped = enabled end
end})
MusicTab:AddButton({Name = "Pausar música", Callback = function()
    if localSound and localSound.IsPlaying then localSound:Pause() end
end})
MusicTab:AddButton({Name = "Continuar música", Callback = function()
    if localSound then localSound:Resume() end
end})
MusicTab:AddButton({Name = "Parar música", Callback = stopLocalMusic})
MusicTab:AddParagraph({Title = "Importante", Text = "Este player toca somente para você. Para outros jogadores ouvirem, use o rádio ou sistema de música oficial do Brookhaven dentro do próprio jogo; o Lola Hub não força áudio global nem chama eventos internos privados."})

-- TELEPORTES: destinos públicos do mapa, sem interagir com outros jogadores.
local TeleportTab = LolaWindow:MakeTab({Title = "Teleportes", Icon = "map-pin"})
TeleportTab:AddSection({"Locais do mapa"})
local teleportLocations = {
    {"Hotel", CFrame.new(192, 4, 272)}, {"Centro urbano", CFrame.new(136, 4, 117)},
    {"Área criminal", CFrame.new(-119, -28, 235)}, {"Casa abandonada", CFrame.new(986, 4, 63)},
    {"Escola", CFrame.new(-312, 4, 211)}, {"Hospital", CFrame.new(-309, 4, 71)},
    {"Banco", CFrame.new(2.28, 4.65, 254.58)}, {"Loja de roupas", CFrame.new(-46.15, 4.65, 253.20)},
    {"Veterinário", CFrame.new(-88.48, 22.05, 262.34)}, {"Cafeteria", CFrame.new(-97.12, 4.65, 254.99)},
    {"Ilha isolada", CFrame.new(-1925, 23, 127)}, {"Subir montanha", CFrame.new(-670, 251, 765)}
}
for _, destination in ipairs(teleportLocations) do
    TeleportTab:AddButton({Name = destination[1], Callback = function()
        local character = LocalPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if root then root.CFrame = destination[2] else warn("Personagem ainda não carregou.") end
    end})
end

-- JOGADOR LOCAL: ajustes temporários no proprio personagem.
local LocalTab = LolaWindow:MakeTab({Title = "Jogador Local", Icon = "user"})
LocalTab:AddSection({"Movimento local"})
LocalTab:AddTextBox({Name = "Velocidade de caminhada", PlaceholderText = "16 a 100", Callback = function(value)
    local number = tonumber(value)
    local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if humanoid and number and number >= 16 and number <= 100 then humanoid.WalkSpeed = number else warn("Use um valor entre 16 e 100.") end
end})
LocalTab:AddTextBox({Name = "Força do pulo", PlaceholderText = "50 a 150", Callback = function(value)
    local number = tonumber(value)
    local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if humanoid and number and number >= 50 and number <= 150 then
        humanoid.UseJumpPower = true
        humanoid.JumpPower = number
    else warn("Use um valor entre 50 e 150.") end
end})
LocalTab:AddButton({Name = "Restaurar movimento padrão", Callback = function()
    local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if humanoid then humanoid.WalkSpeed = 16 humanoid.UseJumpPower = true humanoid.JumpPower = 50 end
end})


-- DASHBOARD LOLA HUB: layout premium com identidade visual propria.
do
    local container = InicioTab.Cont
    for _, child in ipairs(container:GetChildren()) do
        if child:IsA("GuiObject") and child.Name ~= "UIListLayout" and child.Name ~= "UIPadding" then
            child:Destroy()
        end
    end

    local purple = Color3.fromRGB(183, 28, 255)
    local purpleBright = Color3.fromRGB(211, 74, 255)
    local dark = Color3.fromRGB(9, 7, 16)
    local panel = Color3.fromRGB(15, 11, 25)
    local muted = Color3.fromRGB(177, 164, 196)
    local white = Color3.fromRGB(248, 241, 255)

    local function make(className, parent, props)
        local obj = Instance.new(className)
        for key, value in pairs(props or {}) do obj[key] = value end
        obj.Parent = parent
        return obj
    end

    local function round(obj, radius)
        make("UICorner", obj, {CornerRadius = UDim.new(0, radius or 12)})
    end

    local function outline(obj, color, thickness, transparency)
        return make("UIStroke", obj, {
            Color = color or purple,
            Thickness = thickness or 1,
            Transparency = transparency or 0.15
        })
    end

    local function label(parent, text, pos, size, fontSize, color, bold)
        return make("TextLabel", parent, {
            BackgroundTransparency = 1,
            Position = pos,
            Size = size,
            Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
            Text = text,
            TextColor3 = color or white,
            TextSize = fontSize or 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
            TextWrapped = true
        })
    end

    local root = make("Frame", container, {
        Name = "LolaPremiumDashboard",
        Size = UDim2.new(1, 0, 0, 545),
        BackgroundTransparency = 1,
        LayoutOrder = -100,
        ClipsDescendants = false
    })

    -- Linha de assinatura visual no topo da central.
    local headerAccent = make("Frame", root, {
        Position = UDim2.fromOffset(62, 51),
        Size = UDim2.new(0.34, 0, 0, 2),
        BackgroundColor3 = purpleBright,
        BorderSizePixel = 0
    })
    round(headerAccent, 2)
    local headerGradient = make("UIGradient", headerAccent, {
        Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(88, 20, 150)), ColorSequenceKeypoint.new(0.5, purpleBright), ColorSequenceKeypoint.new(1, Color3.fromRGB(88, 20, 150))})
    })
    TweenService:Create(headerGradient, TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Offset = Vector2.new(1, 0)}):Play()

    -- Header: avatar, welcome and online status.
    local avatar = make("ImageLabel", root, {
        Position = UDim2.fromOffset(4, 2),
        Size = UDim2.fromOffset(48, 48),
        BackgroundColor3 = panel,
        Image = ""
    })
    round(avatar, 24)
    outline(avatar, purple, 1.5, 0.1)
    local thumbOk, thumb = pcall(function()
        return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
    end)
    if thumbOk then avatar.Image = thumb end

    label(root, "Olá, " .. tostring(LocalPlayer.DisplayName or LocalPlayer.Name) .. "!", UDim2.fromOffset(62, 0), UDim2.new(0.58, -62, 0, 28), 21, white, true)
    label(root, "Seu espaço de controle está pronto.", UDim2.fromOffset(63, 27), UDim2.new(0.58, -63, 0, 20), 12, muted, false)

    local status = make("Frame", root, {
        Position = UDim2.new(1, -142, 0, 10),
        Size = UDim2.fromOffset(132, 30),
        BackgroundColor3 = Color3.fromRGB(28, 13, 43)
    })
    round(status, 16)
    outline(status, Color3.fromRGB(101, 28, 151), 1, 0.3)
    local statusDot = make("Frame", status, {
        Position = UDim2.fromOffset(12, 10),
        Size = UDim2.fromOffset(9, 9),
        BackgroundColor3 = Color3.fromRGB(35, 235, 113)
    })
    round(statusDot, 10)
    TweenService:Create(statusDot, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.55}):Play()
    label(status, "CONECTADO", UDim2.fromOffset(28, 0), UDim2.new(1, -32, 1, 0), 11, white, true)

    -- Three live summary cards (only values that can be read locally are shown).
    local stats = make("Frame", root, {
        Position = UDim2.fromOffset(0, 62),
        Size = UDim2.new(1, 0, 0, 76),
        BackgroundTransparency = 1
    })
    local statLayout = make("UIGridLayout", stats, {
        CellPadding = UDim2.fromOffset(10, 0),
        CellSize = UDim2.new(0.333, -7, 1, 0),
        FillDirectionMaxCells = 3,
        SortOrder = Enum.SortOrder.LayoutOrder
    })

    local function statCard(order, icon, heading, value, detail)
        local card = make("Frame", stats, {
            BackgroundColor3 = panel,
            LayoutOrder = order
        })
        round(card, 13)
        local cardStroke = outline(card, Color3.fromRGB(125, 28, 190), 1.2, 0.12)
        card.MouseEnter:Connect(function()
            TweenService:Create(card, TweenInfo.new(0.16, Enum.EasingStyle.Quad), {BackgroundColor3 = Color3.fromRGB(27, 12, 43)}):Play()
            TweenService:Create(cardStroke, TweenInfo.new(0.16), {Transparency = 0.02, Thickness = 1.7}):Play()
        end)
        card.MouseLeave:Connect(function()
            TweenService:Create(card, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {BackgroundColor3 = panel}):Play()
            TweenService:Create(cardStroke, TweenInfo.new(0.2), {Transparency = 0.12, Thickness = 1.2}):Play()
        end)
        make("UIGradient", card, {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(29, 10, 48)),
                ColorSequenceKeypoint.new(1, dark)
            }),
            Rotation = 15
        })
        label(card, icon, UDim2.fromOffset(12, 7), UDim2.fromOffset(42, 58), 29, purpleBright, true)
        label(card, heading, UDim2.fromOffset(60, 8), UDim2.new(1, -68, 0, 18), 12, white, false)
        local valueLabel = label(card, value, UDim2.fromOffset(60, 25), UDim2.new(1, -68, 0, 25), 20, white, true)
        local detailLabel = label(card, detail, UDim2.fromOffset(60, 50), UDim2.new(1, -68, 0, 17), 10, muted, false)
        return valueLabel, detailLabel
    end

    statCard(1, "♛", "Módulos", "6", "Disponíveis")
    local playerCountLabel = statCard(2, "♟", "Jogadores", tostring(#Players:GetPlayers()), "Neste servidor")
    local fpsLabel = statCard(3, "⚡", "FPS", "--", "Medindo desempenho")

    Players.PlayerAdded:Connect(function() playerCountLabel.Text = tostring(#Players:GetPlayers()) end)
    Players.PlayerRemoving:Connect(function() task.defer(function() playerCountLabel.Text = tostring(#Players:GetPlayers()) end) end)
    task.spawn(function()
        while root.Parent do
            local frames = 0
            local connection = RunService.RenderStepped:Connect(function() frames = frames + 1 end)
            task.wait(1)
            if connection then connection:Disconnect() end
            if fpsLabel and fpsLabel.Parent then fpsLabel.Text = tostring(frames) end
        end
    end)

    -- Main two-column section.
    local left = make("Frame", root, {
        Position = UDim2.fromOffset(0, 150),
        Size = UDim2.new(0.625, -5, 0, 310),
        BackgroundColor3 = dark
    })
    round(left, 14)
    outline(left, purple, 1.1, 0.18)
    label(left, "⌘  Recursos em destaque", UDim2.fromOffset(14, 5), UDim2.new(0.75, 0, 0, 28), 16, white, true)
    label(left, "ABRIR", UDim2.new(1, -62, 0, 5), UDim2.fromOffset(48, 28), 10, purpleBright, true)

    local function moduleButton(parent, y, icon, title, desc, callback)
        local row = make("TextButton", parent, {
            Position = UDim2.fromOffset(10, y),
            Size = UDim2.new(1, -20, 0, 49),
            BackgroundColor3 = panel,
            Text = "",
            AutoButtonColor = false
        })
        round(row, 10)
        local rowScale = make("UIScale", row, {Scale = 1})
        local rowStroke = outline(row, Color3.fromRGB(105, 34, 153), 1, 0.32)
        row.MouseEnter:Connect(function()
            TweenService:Create(row, TweenInfo.new(0.14), {BackgroundColor3 = Color3.fromRGB(29, 13, 46)}):Play()
            TweenService:Create(rowScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {Scale = 1.012}):Play()
            TweenService:Create(rowStroke, TweenInfo.new(0.14), {Transparency = 0.02, Thickness = 1.5}):Play()
        end)
        row.MouseLeave:Connect(function()
            TweenService:Create(row, TweenInfo.new(0.18), {BackgroundColor3 = panel}):Play()
            TweenService:Create(rowScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {Scale = 1}):Play()
            TweenService:Create(rowStroke, TweenInfo.new(0.18), {Transparency = 0.32, Thickness = 1}):Play()
        end)
        label(row, icon, UDim2.fromOffset(10, 3), UDim2.fromOffset(38, 42), 23, purpleBright, true)
        label(row, title, UDim2.fromOffset(54, 5), UDim2.new(1, -155, 0, 20), 13, white, true)
        label(row, desc, UDim2.fromOffset(54, 25), UDim2.new(1, -155, 0, 17), 10, muted, false)
        local action = make("TextLabel", row, {
            Position = UDim2.new(1, -105, 0.5, -14),
            Size = UDim2.fromOffset(94, 28),
            BackgroundColor3 = Color3.fromRGB(111, 0, 214),
            Text = "Abrir  ›",
            TextColor3 = white,
            TextSize = 11,
            Font = Enum.Font.GothamBold
        })
        round(action, 14)
        row.Activated:Connect(callback)
        return row
    end

    moduleButton(left, 42, "🚗", "Veículos", "Lista, câmera e velocidade", function() VehicleTab:Enable() end)
    moduleButton(left, 96, "♟", "Jogadores", "Lista e câmera local", function() PlayerTab:Enable() end)
    moduleButton(left, 150, "♫", "Música", "Player de áudio local", function() MusicTab:Enable() end)
    moduleButton(left, 204, "⌖", "Teleportes", "Locais do mapa", function() TeleportTab:Enable() end)

    local right = make("Frame", root, {
        Position = UDim2.new(0.625, 5, 0, 150),
        Size = UDim2.new(0.375, -5, 0, 310),
        BackgroundColor3 = dark
    })
    round(right, 14)
    outline(right, purple, 1.1, 0.18)
    label(right, "⚙  Configurações rápidas", UDim2.fromOffset(12, 5), UDim2.new(1, -24, 0, 28), 14, white, true)

    local function quickToggle(y, title, initial, callback)
        local button = make("TextButton", right, {
            Position = UDim2.fromOffset(10, y),
            Size = UDim2.new(1, -20, 0, 38),
            BackgroundColor3 = panel,
            Text = "",
            AutoButtonColor = false
        })
        round(button, 9)
        label(button, title, UDim2.fromOffset(10, 0), UDim2.new(1, -70, 1, 0), 11, white, false)
        local track = make("Frame", button, {
            Position = UDim2.new(1, -48, 0.5, -9),
            Size = UDim2.fromOffset(38, 18),
            BackgroundColor3 = initial and Color3.fromRGB(139, 0, 224) or Color3.fromRGB(66, 58, 76)
        })
        round(track, 12)
        local knob = make("Frame", track, {
            Position = initial and UDim2.new(1, -16, 0, 2) or UDim2.fromOffset(2, 2),
            Size = UDim2.fromOffset(14, 14),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        })
        round(knob, 10)
        local enabled = initial
        button.Activated:Connect(function()
            enabled = not enabled
            TweenService:Create(track, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {BackgroundColor3 = enabled and Color3.fromRGB(151, 20, 239) or Color3.fromRGB(66, 58, 76)}):Play()
            TweenService:Create(knob, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = enabled and UDim2.new(1, -16, 0, 2) or UDim2.fromOffset(2, 2)}):Play()
            callback(enabled)
        end)
    end

    quickToggle(42, "Velocidade (32)", false, function(enabled)
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.WalkSpeed = enabled and 32 or 16 end
    end)
    quickToggle(84, "Pulo alto (80)", false, function(enabled)
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.UseJumpPower = true
            humanoid.JumpPower = enabled and 80 or 50
        end
    end)
    quickToggle(126, "Repetir música", musicLooped, function(enabled)
        musicLooped = enabled
        if localSound then localSound.Looped = enabled end
    end)
    quickToggle(168, "RGB na minha casa", false, function(enabled)
        if houseRgbConnection then houseRgbConnection:Disconnect() houseRgbConnection = nil end
        if enabled then
            houseRgbConnection = RunService.RenderStepped:Connect(function()
                local lots = Workspace:FindFirstChild("001_Lots")
                local myHouse = lots and lots:FindFirstChild(LocalPlayer.Name .. "House")
                local model = myHouse and myHouse:FindFirstChild("HousePickedByPlayer")
                model = model and model:FindFirstChild("HouseModel")
                if model then
                    local color = Color3.fromHSV((os.clock() * 0.15) % 1, 0.85, 1)
                    for _, part in ipairs(model:GetDescendants()) do
                        if part:IsA("BasePart") then part.Color = color end
                    end
                end
            end)
        end
    end)

    local teleportButton = make("TextButton", right, {
        Position = UDim2.fromOffset(10, 214),
        Size = UDim2.new(1, -20, 0, 38),
        BackgroundColor3 = Color3.fromRGB(105, 0, 205),
        Text = "⌖   Abrir teleportes",
        TextColor3 = white,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = true
    })
    round(teleportButton, 9)
    teleportButton.Activated:Connect(function() TeleportTab:Enable() end)

    local musicButton = make("TextButton", right, {
        Position = UDim2.fromOffset(10, 260),
        Size = UDim2.new(1, -20, 0, 38),
        BackgroundColor3 = Color3.fromRGB(28, 15, 42),
        Text = "♫   Abrir player de música",
        TextColor3 = white,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = true
    })
    round(musicButton, 9)
    outline(musicButton, Color3.fromRGB(104, 33, 147), 1, 0.25)
    musicButton.Activated:Connect(function() MusicTab:Enable() end)

    -- Bottom promotional banner and clear local-only note.
    local banner = make("Frame", root, {
        Position = UDim2.fromOffset(0, 470),
        Size = UDim2.new(0.625, -5, 0, 66),
        BackgroundColor3 = Color3.fromRGB(30, 8, 49)
    })
    round(banner, 12)
    outline(banner, purple, 1, 0.1)
    local bannerGradient = make("UIGradient", banner, {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(75, 0, 128)),
            ColorSequenceKeypoint.new(0.48, Color3.fromRGB(24, 9, 39)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(83, 0, 132))
        }),
        Rotation = 10
    })
    TweenService:Create(bannerGradient, TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Offset = Vector2.new(1, 0)}):Play()
    label(banner, "♛", UDim2.fromOffset(12, 3), UDim2.fromOffset(52, 58), 36, purpleBright, true)
    label(banner, "LOLA HUB", UDim2.fromOffset(68, 8), UDim2.new(1, -78, 0, 27), 21, white, true)
    label(banner, "WINTER ROYALE  •  CHRISTMAS 3.0", UDim2.fromOffset(69, 34), UDim2.new(1, -80, 0, 20), 10, Color3.fromRGB(255, 205, 99), true)

    local note = make("Frame", root, {
        Position = UDim2.new(0.625, 5, 0, 470),
        Size = UDim2.new(0.375, -5, 0, 66),
        BackgroundColor3 = panel
    })
    round(note, 12)
    outline(note, Color3.fromRGB(132, 93, 42), 1, 0.25)
    label(note, "CONTROLES LOCAIS", UDim2.fromOffset(12, 5), UDim2.new(1, -24, 0, 20), 11, Color3.fromRGB(255, 211, 112), true)
    label(note, "Alguns ajustes afetam somente a sua sessão.", UDim2.fromOffset(12, 25), UDim2.new(1, -24, 0, 34), 10, muted, false)
end


return lolalib
