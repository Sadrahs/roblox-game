--!strict
-- Adds a gold [VIP] tag in chat for players who own the VIP pass.

local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")

local ChatTags = {}

function ChatTags.start()
	TextChatService.OnIncomingMessage = function(message: TextChatMessage)
		local source = message.TextSource
		local sender = source and Players:GetPlayerByUserId(source.UserId)
		if sender and sender:GetAttribute("Pass_VIP") == true then
			local properties = Instance.new("TextChatMessageProperties")
			properties.PrefixText = '<font color="#FFD23C">[VIP]</font> ' .. message.PrefixText
			return properties
		end
		return nil
	end
end

return ChatTags
