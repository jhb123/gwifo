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

-- The detector network window (scripts/gui/network_panel.lua), opened from the shortcut bar or
-- with ALT + N, and with ALT + H at its statistics tab. Its icon is drawn by
-- art/icons/shortcut_icon.py.
data:extend({
  {
    type = "custom-input",
    name = "gw-toggle-observatory",
    key_sequence = "ALT + H",
    action = "lua",
    order = "b[network]-b[statistics]",
  },
  {
    type = "custom-input",
    name = "gw-toggle-network",
    key_sequence = "ALT + N",
    action = "lua",
    order = "b[network]-a[detectors]",
  },
  {
    type = "shortcut",
    name = "gw-network",
    order = "z[gwifo]-b[network]",
    action = "lua",
    associated_control_input = "gw-toggle-network",
    toggleable = true,
    icon = "__gwifo__/graphics/shortcut/network-x56.png",
    icon_size = 56,
    small_icon = "__gwifo__/graphics/shortcut/network-x24.png",
    small_icon_size = 24,
  },
})

-- The seismic survey (scripts/survey.lua), from the shortcut bar or with ALT + V.
data:extend({
  {
    type = "custom-input",
    name = "gw-toggle-survey",
    key_sequence = "ALT + V",
    action = "lua",
    order = "c[survey]",
  },
  {
    type = "shortcut",
    name = "gw-survey",
    order = "z[gwifo]-c[survey]",
    action = "lua",
    associated_control_input = "gw-toggle-survey",
    toggleable = true,
    icon = "__gwifo__/graphics/shortcut/survey-x56.png",
    icon_size = 56,
    small_icon = "__gwifo__/graphics/shortcut/survey-x24.png",
    small_icon_size = 24,
  },
})
