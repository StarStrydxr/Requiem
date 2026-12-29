-- How the mod looks and speaks to each faction's players, in FAF's faction order.
--
--   accent    what can be chosen, and headings
--   dark, card, over, off   the panels, the cards on them, a card under the mouse, and one that can't be chosen
--   says      headings, by what the screen is about

Factions = {
    {
        name = 'UEF', icon = 'uef',
        accent = 'ff6fb8ff', dark = 'f00b1420', card = 'f0142436', over = 'f0254463', off = 'f00d1722', line = 'ff3b5f82',
        says = {
            muster = 'Who are we sending?',
            route = 'Choose your next deployment',
            supplies = 'Requisition office',
            merchant = 'A contractor with a full hold',
            workshop = 'Field workshop',
            fallen = 'Your commander is lost',
            stop = 'Sector secured',
            gate = 'Gate locked. Deploying in',
            arrive = 'Commander on the ground',
        },
    },
    {
        name = 'Aeon', icon = 'aeon',
        accent = 'ff9be564', dark = 'f00d170c', card = 'f0182b17', over = 'f02d4f29', off = 'f0101b10', line = 'ff4d7a41',
        says = {
            muster = 'Who answers the call?',
            route = 'Where does The Way lead?',
            supplies = 'Offerings of the faithful',
            merchant = 'A trader seeks an audience',
            workshop = 'Hall of refinement',
            fallen = 'Your avatar has fallen',
            stop = 'This place is at peace',
            gate = 'The gate opens in',
            arrive = 'Your avatar walks the ground',
        },
    },
    {
        name = 'Cybran', icon = 'cybran',
        accent = 'ffff6a4d', dark = 'f0190a09', card = 'f02c1311', over = 'f0542420', off = 'f01c0e0d', line = 'ff8a3a30',
        says = {
            muster = 'Select an operative',
            route = 'Select the next node',
            supplies = 'Black market uplink',
            merchant = 'An unlisted vendor',
            workshop = 'Upgrade bay',
            fallen = 'Connection to your commander lost',
            stop = 'Node liberated',
            gate = 'Gate breached. Jumping in',
            arrive = 'Symbiont online',
        },
    },
    {
        name = 'Seraphim', icon = 'seraphim',
        accent = 'ffffd65c', dark = 'f014130a', card = 'f0292612', over = 'f04d4720', off = 'f01a180d', line = 'ff857331',
        says = {
            muster = 'Which of us descends?',
            route = 'Which world is next?',
            supplies = 'Tribute',
            merchant = 'One who came to bargain',
            workshop = 'The shaping chamber',
            fallen = 'Your vessel is broken',
            stop = 'They are silenced',
            gate = 'The rift opens in',
            arrive = 'Your vessel has crossed',
        },
    },
}

--- A faction's own, or the UEF's for one that has none here.
---@param faction number FAF's faction index
---@return table
function Of(faction)
    return Factions[faction] or Factions[1]
end
