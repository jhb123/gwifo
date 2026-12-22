-- Clicking a pump chamber or a beam tube opens its vacuum panel. Pump chambers are
-- electric-energy interfaces, which open no GUI of their own, so the click is caught
-- with a custom input tied to the game's open-GUI control.
data:extend({
  {
    type = "custom-input",
    name = "gw-open-vacuum-panel",
    key_sequence = "",
    linked_game_control = "open-gui",
  },
})
