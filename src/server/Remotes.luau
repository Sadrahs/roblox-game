--!strict
-- Creates RemoteEvents under ReplicatedStorage.Remotes (server only).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local folder: Folder? = nil

local function getFolder(): Folder
	if folder then
		return folder
	end
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	local f: Folder
	if existing and existing:IsA("Folder") then
		f = existing
	else
		f = Instance.new("Folder")
		f.Name = "Remotes"
		f.Parent = ReplicatedStorage
	end
	folder = f
	return f
end

function Remotes.event(name: string): RemoteEvent
	local parent = getFolder()
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = parent
	return remote
end

function Remotes.func(name: string): RemoteFunction
	local parent = getFolder()
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("RemoteFunction") then
		return existing
	end
	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.Parent = parent
	return remote
end

return Remotes
