-- The burdens of this run, and what they come to. What there are is data: /mods/requiem/data/burdens.lua.

local Data = import('/mods/requiem/data/burdens.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')

-- id -> true
local Carried = {}

local function Find(id)
    for _, burden in ipairs(Data.Burdens) do
        if burden.id == id then
            return burden
        end
    end
end

--- Starts a run with these, or with none.
---@param ids any a list, which can come from a player's profile
---@return boolean fine
function StartRun(ids)
    Carried = {}
    for _, id in ipairs(type(ids) == 'table' and ids or {}) do
        if type(id) ~= 'string' or not Find(id) then
            Carried = {}
            return false
        end
        Carried[id] = true
    end
    return true
end

---@return string[] ids in the data's order
function Pack()
    local ids = {}
    for _, burden in ipairs(Data.Burdens) do
        if Carried[burden.id] then
            table.insert(ids, burden.id)
        end
    end
    return ids
end

---@return number
function Count()
    return table.getn(Pack())
end

---@return string[]
function Names()
    local names = {}
    for _, id in ipairs(Pack()) do
        table.insert(names, Find(id).name)
    end
    return names
end

--- One of the numbers that burdens set, or what it is without them.
---@param what string
---@param otherwise number
---@return number
function Of(what, otherwise)
    for _, burden in ipairs(Data.Burdens) do
        if Carried[burden.id] and burden.does[what] then
            return burden.does[what]
        end
    end
    return otherwise
end

--- Choosing them: cards to turn on and off, up to as many as the player may carry.
---@param army number
---@param most number
---@return table screen
function Screen(army, most)
    local full = Count() >= most
    local choices = {}
    for _, burden in ipairs(Data.Burdens) do
        local carried = Carried[burden.id]
        table.insert(choices, {
            Icon = 'burden', Name = burden.name, Text = burden.text,
            Chosen = carried, Off = not carried and full, Foot = carried and 'Carried' or not full and 'Carry' or '',
        })
    end
    local count = Count()
    table.insert(choices, { Button = true, Name = count == 0 and 'Carry none' or count == 1 and 'Carry this one' or 'Carry these ' .. count })
    return {
        Title = 'Burdens',
        Text = 'Winning on Hard earned you these. You may carry ' .. most .. '. Win with as many, and you may carry one more.',
        Choices = choices,
        OnPick = function(picker, choice)
            local burden = Data.Burdens[choice]
            if burden then
                Carried[burden.id] = not Carried[burden.id] or nil
                return Screen(army, most)
            end
            Log.Info('burdens: ' .. (count == 0 and 'none' or table.concat(Pack(), ', ')))
        end,
    }
end
