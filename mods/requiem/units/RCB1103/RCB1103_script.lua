-- The Reclaimed's T1 mass extractor, the Nodder.

local TMassCollectionUnit = import('/lua/terranunits.lua').TMassCollectionUnit
local Structures = import('/mods/requiem/modules/units/Structures.lua')

RCB1103 = ClassUnit(Structures.Outgrown(Structures.Pumping(TMassCollectionUnit), 0.56)) {}

TypeClass = RCB1103
