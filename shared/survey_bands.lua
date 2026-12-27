-- The colours of the seismic survey (scripts/survey.lua), from quiet ground to loud: the least
-- share of its range that a detector keeps with a chamber on ground of that colour.
return {
  {least = 0.99, colour = {0.15, 0.70, 0.60}},
  {least = 0.95, colour = {0.55, 0.85, 0.30}},
  {least = 0.90, colour = {0.95, 0.90, 0.25}},
  {least = 0.75, colour = {1.00, 0.60, 0.15}},
  {least = 0.50, colour = {0.95, 0.25, 0.15}},
  {least = 0.00, colour = {0.50, 0.05, 0.25}},
}
