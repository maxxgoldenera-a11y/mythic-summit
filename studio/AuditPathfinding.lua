-- Read-only local pathfinding audit. Run in Studio during Play on the server.
-- This does not move characters or modify the world.
local PathfindingService = game:GetService("PathfindingService")
local HttpService = game:GetService("HttpService")
local root = assert(workspace:FindFirstChild("MYTHIC_SUMMIT_GENERATED"), "Missing generated world")
local route = assert(root:FindFirstChild("RouteAndCheckpoints"), "Missing route")
local spawn = assert(root:FindFirstChild("MythicSummitSpawn", true), "Missing base spawn")

local configs = {
    {name = "default", params = {}},
    {name = "jump", params = {AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4}},
    {name = "noJump", params = {AgentRadius = 2, AgentHeight = 5, AgentCanJump = false}},
    {name = "small", params = {AgentRadius = 1, AgentHeight = 4, AgentCanJump = true}},
}

local report = {}
local function coordinates(v)
    return {v.X, v.Y, v.Z}
end
for _, config in configs do
    local rows = {}
    local start = spawn.Position + Vector3.new(0, 3, 0)
    for segment = 1, 18 do
        local pad = assert(route:FindFirstChild(string.format("Checkpoint_%02d", segment)), "Missing checkpoint")
        local destination = pad.Position + Vector3.new(0, 2, 0)
        local path = PathfindingService:CreatePath(config.params)
        local ok, err = pcall(function()
            path:ComputeAsync(start, destination)
        end)
        local row = {
            segment = segment,
            status = path.Status.Name,
            start = coordinates(start),
            destination = coordinates(destination),
            waypoints = 0,
            jumps = 0,
        }
        if not ok then
            row.error = tostring(err)
        elseif path.Status == Enum.PathStatus.Success then
            local waypoints = path:GetWaypoints()
            row.waypoints = #waypoints
            for _, waypoint in waypoints do
                if waypoint.Action == Enum.PathWaypointAction.Jump then
                    row.jumps += 1
                end
            end
            if #waypoints > 0 then
                row.first = coordinates(waypoints[1].Position)
                row.last = coordinates(waypoints[#waypoints].Position)
            end
        end
        table.insert(rows, row)
        path:Destroy()
        start = destination
        task.wait()
    end
    report[config.name] = rows
end
print(HttpService:JSONEncode(report))
return report
