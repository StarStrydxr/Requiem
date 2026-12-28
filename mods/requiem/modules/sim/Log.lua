-- Everything Requiem writes to the game's log, so that a run can be followed from it afterwards:
--   Requiem: [1:23] ...         what happened in the run
--   Requiem debug: [1:23] ...   details, only with debugging on
--   Requiem error: [1:23] ...   something broke. The run carries on if it can
-- The debug panel shows the last few lines.

local Kept = 10

Debugging = false
Errors = 0
Recent = {} -- oldest first

local function Write(write, prefix, text)
    local now = math.floor(GetGameTimeSeconds())
    text = string.format('[%d:%02d] ', math.floor(now / 60), math.mod(now, 60)) .. text
    write(prefix .. text)
    table.insert(Recent, text)
    if table.getn(Recent) > Kept then
        table.remove(Recent, 1)
    end
end

function SetDebugging(on)
    Debugging = on
end

function Info(text)
    Write(LOG, 'Requiem: ', text)
end

function Debug(text)
    if Debugging then
        Write(LOG, 'Requiem debug: ', text)
    end
end

function Error(text)
    Errors = Errors + 1
    Write(WARN, 'Requiem error: ', text)
end

--- Runs a function and logs its error, if it has one, instead of ending whatever called it.
--- The function can't wait (`WaitTicks`): the original game's Lua doesn't allow that inside `pcall`.
---@param what string what was being done, for the log
---@param run function
---@return boolean ok
---@return any result
function Guard(what, run, a, b, c)
    local ok, result = xpcall(function() return run(a, b, c) end, function(message)
        return tostring(message) .. '\n' .. debug.traceback()
    end)
    if not ok then
        Error(what .. ': ' .. tostring(result))
    end
    return ok, result
end
