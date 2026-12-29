-- Burdens: what makes a run on Hard harder still. The first player chooses them before it starts, as many
-- as they may carry. Winning a run on Hard with as many as that lets a player carry one more.
--
--   id     permanent: saved runs name it. Never rename or reuse one
--   does   which of the numbers below it sets, and to what. No two set the same one
--
--   prices         what everything on sale costs, times this
--   pay            what won fights pay, times this
--   strength       how big the enemy's waves are, times this
--   haste          how long they take to come, times this
--   health         the health of whatever has to be hunted down, times this
--   fewerChoices   how many choices fewer a reward has
--   stepsBehind    how many of its improvements your base is behind
--   noWorkshops    a workshop on the route is an event instead, if it's 1

-- A run has to have this many acts for winning it to count.
LeastActs = 3

Burdens = {
    { id = 'dear', name = 'Hard bargains', text = 'Everything on sale costs 40% more.', does = { prices = 1.4 } },
    { id = 'poor', name = 'Lean pickings', text = 'Fights pay a third less.', does = { pay = 0.67 } },
    { id = 'narrow', name = 'Narrow choice', text = 'You choose a reward from two, not three.', does = { fewerChoices = 1 } },
    { id = 'closed', name = 'Nobody mends', text = 'There are no workshops. Something else is there instead.', does = { noWorkshops = 1 } },
    { id = 'swollen', name = 'Swollen ranks', text = 'Enemy waves are 15% bigger.', does = { strength = 1.15 } },
    { id = 'hasty', name = 'No time', text = 'Enemy waves come 15% sooner, the first one too.', does = { haste = 0.85 } },
    { id = 'tough', name = 'Thick skins', text = 'Enemy commanders and support commanders have 40% more health.', does = { health = 1.4 } },
    { id = 'behind', name = 'Old plans', text = 'Your base is always one improvement behind.', does = { stepsBehind = 1 } },
}
