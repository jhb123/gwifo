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

-- The observatory's statistics window (scripts/gui/observatory.lua), opened from the
-- shortcut bar or with ALT + G, as the production statistics are with P. Its icon is drawn by
-- art/icons/shortcut_icon.py.
data:extend({
  {
    type = "custom-input",
    name = "gw-toggle-observatory",
    key_sequence = "ALT + G",
    action = "lua",
    order = "a[observatory]",
  },
  {
    type = "shortcut",
    name = "gw-observatory",
    order = "z[gwifo]-a[observatory]",
    action = "lua",
    associated_control_input = "gw-toggle-observatory",
    toggleable = true,
    icon = "__gwifo__/graphics/shortcut/observatory-x56.png",
    icon_size = 56,
    small_icon = "__gwifo__/graphics/shortcut/observatory-x24.png",
    small_icon_size = 24,
  },
})
