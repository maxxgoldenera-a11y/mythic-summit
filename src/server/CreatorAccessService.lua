--!strict
-- Server-only owner authorization. Never trust a username or client-supplied role.
local CreatorConfig = require(script.Parent.CreatorConfig)

local CreatorAccessService = {}

function CreatorAccessService.IsCreator(player: Player): boolean
	local ownerUserId = CreatorConfig.OwnerUserId
	return ownerUserId > 0 and player.UserId == ownerUserId
end

function CreatorAccessService.RequireCreator(player: Player): (boolean, string?)
	if not CreatorAccessService.IsCreator(player) then
		return false, "Creator access required."
	end

	return true, nil
end

return CreatorAccessService
