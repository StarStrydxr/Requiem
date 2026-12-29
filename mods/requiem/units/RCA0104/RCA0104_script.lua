-- The Reclaimed's T2 transport, the Stevedore.

local AirTransport = import('/lua/defaultunits.lua').AirTransport
local TDFRiotWeapon = import('/lua/terranweapons.lua').TDFRiotWeapon
local Spin = import('/mods/requiem/modules/units/Parts.lua').Spin

local Fans = { 'Fan_Front_Left', 'Fan_Front_Right', 'Fan_Middle_Left', 'Fan_Middle_Right', 'Fan_Back_Left', 'Fan_Back_Right' }

RCA0104 = ClassUnit(AirTransport) {
    PlayDestructionEffects = true,
    AirDestructionEffectBones = Fans,

    Weapons = {
        FrontGun = ClassWeapon(TDFRiotWeapon) { FxMuzzleFlashScale = 0.4 },
        BackGun = ClassWeapon(TDFRiotWeapon) { FxMuzzleFlashScale = 0.4 },
    },

    OnStopBeingBuilt = function(self, builder, layer)
        AirTransport.OnStopBeingBuilt(self, builder, layer)
        for number, fan in ipairs(Fans) do
            Spin(self, fan, 'y', math.mod(number, 2) == 0 and -700 or 760)
        end
    end,
}

TypeClass = RCA0104
