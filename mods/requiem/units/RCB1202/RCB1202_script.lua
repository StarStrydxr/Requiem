-- The Reclaimed's T2 mass extractor, the Wildcat.

local TMassCollectionUnit = import('/lua/terranunits.lua').TMassCollectionUnit
local Pumping = import('/mods/requiem/modules/units/Structures.lua').Pumping

RCB1202 = ClassUnit(Pumping(TMassCollectionUnit)) {}

TypeClass = RCB1202
