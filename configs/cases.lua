-- Phone cases - a case is designed and bought at a case store in the world, where the player's own
-- phone is shown in 3D and dressed as they choose. A case is a shell in one of seven styles and any
-- of 64 colours, with an optional pattern, accessory and charm. Other players see the case.
-- Vanguard's sd-phone-props omits all sticker models, including gallery photos.
-- If sd-phone-props is missing, the stores still sell cases but cannot show them.
--
-- A bought case is an inventory item: use it and it is fitted to the phone you are using (the one
-- you last took out). It then belongs to that phone: it is kept on the phone's own item, so it
-- shows on that phone only, each phone can have its own, and it goes with the phone when the phone
-- is given, sold or stolen. Fitting another hands the old one back, and so does taking it off (the
-- phone's Settings, Phone Case). A loose case can be given, traded or sold like anything else.

return {
    Enabled  = true,    -- false: no stores, no case item, and nobody's case is drawn
    Account  = 'bank',  -- what a case is paid from. Only 'bank' is supported.

    -- The item a case is. It needs to exist in your inventory (see the README: one item, not
    -- stackable, usable) and the inventory has to keep data on single items, because the design is
    -- stored on the item itself. ox_inventory, qb-inventory, qs-inventory and the others sd-phone
    -- reads SIM cards from all do.
    --   * AsItems = false, or an inventory that cannot keep data on an item: there is no item.
    --     A bought case goes on a list the character keeps (MaxOwned of them) and is swapped at any
    --     case store under "Your cases".
    Item     = 'phone_case',
    AsItems  = true,

    -- The chat command that lists a player's phones and lets them fit a case from their pockets to
    -- one, or take one off. It exists for inventories that have no buttons on their items. With
    -- ox_inventory the same actions are buttons on the phone and case items (see the README), so the
    -- command is left out there unless CommandAlways is true. false: no command at all.
    Command       = 'phonecase',
    CommandAlways = false,
    MaxOwned = 12,      -- only without items: designs a character can keep

    -- Vespucci Digital Den, behind the second display. vrp_shops shop 5 handles phones and the blip.
    -- client/casestore.lua subtracts 1.0 from Z when spawning the clerk on the 3.3739 floor.
    Stores = {
        { name = 'Digital Den', coords = vec4(-1234.9365, -1440.9953, 4.3739, 215.0), ped = 'a_f_y_hipster_02' },
    },
    Blip = false,
    Radius = 8.0,       -- metres from a store's clerk within which a case can be bought

    -- The phone on show stands in a studio (sd_case_studio in sd-phone-props): a dark room with a
    -- curved screen wall behind the phone that moves in the colour of the case being designed, far
    -- from the store, where no weather or daylight reaches. false, or an sd-phone-props without the
    -- studio, shows the phone in front of whatever is behind the clerk instead.
    Studio = false,

    -- What each part costs. A case's price is its style plus every extra it carries; colours are
    -- free. Give Pattern, Accessory or Charm one number for all of them, or a table by
    -- name with `default` for the rest: Pattern = { default = 120, carbon = 250 }.
    Prices = {
        Style = {
            slim    = 150,   -- a thin satin shell
            gloss   = 200,   -- the same shell, polished
            fabric  = 300,   -- woven cloth
            leather = 450,   -- pebbled leather
            wallet  = 600,   -- leather with a card pocket (no accessory on it)
            rugged  = 500,   -- a thick rubber bumper case
            bumper  = 350,   -- a metal frame only: the back of the phone stays bare
        },
        Pattern   = 120,
        Accessory = { default = 90, ring = 110 },
        Charm     = { default = 75, lanyard = 60, pearls = 140, beads = 90 },
    },

    -- Frame colours that already come in a case and so cannot take another. The props for these
    -- are the phone inside a leather case; putting a second one over it would fight for space.
    NoCase = { 'leather_brown', 'leather_black', 'leather_tan' },
}
