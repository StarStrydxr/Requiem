-- Expedition: one player takes a few things from their vault along, and can bring others home.
-- Only technologies, relics and base modules can be taken: no money, no blueprints, and never a RAS
-- fragment (MAINTAINING.md, "The rules that must hold").

-- What's in the vault of somebody who has never been on one.
Starters = {
    tech = { 'air' },
    relic = { 'light_frames' },
    module = { 'missile_defence' },
}

-- How much a player can take along, counted in what it would cost at a merchant. It grows with every act
-- beyond which they've ever come home.
Hold = { first = 200, perAct = 40 }

-- How much stronger the enemy is for every 100 CC of it.
Strength = 0.08

-- How many things a player can bring home, by how it went.
Home = {
    first = 1, -- and as many more as acts were beaten
    lost = 1, -- what can be saved from an expedition that was lost
}
