
-- Requiem: its screens. They stay empty until the sim says that a run is on.
do
    local BaseCreateUI = CreateUI

    function CreateUI(isReplay)
        BaseCreateUI(isReplay)
        import('/mods/requiem/modules/ui/Main.lua').Create(mapGroup)
    end
end
