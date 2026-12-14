local M = {}

local function hex_to_rgb(hex)
  local r, g, b = hex:match("^#(%x%x)(%x%x)(%x%x)$")
  return tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)
end

---@param fg string
---@param bg string
---@param alpha number 0 = bg, 1 = fg
function M.blend(fg, bg, alpha)
  local fr, fg_, fb = hex_to_rgb(fg)
  local br, bg_, bb = hex_to_rgb(bg)

  local function mix(a, b)
    return math.floor(math.min(math.max(0, alpha * a + (1 - alpha) * b), 255) + 0.5)
  end

  return string.format("#%02X%02X%02X", mix(fr, br), mix(fg_, bg_), mix(fb, bb))
end

M.mocha = {
  rosewater = "#F5E0DC",
  flamingo = "#F2CDCD",
  pink = "#F5C2E7",
  mauve = "#CBA6F7",
  red = "#F38BA8",
  maroon = "#EBA0AC",
  peach = "#FAB387",
  yellow = "#F9E2AF",
  green = "#A6E3A1",
  teal = "#94E2D5",
  sky = "#89DCEB",
  sapphire = "#74C7EC",
  blue = "#89B4FA",
  lavender = "#B4BEFE",

  text = "#E0E6EC",
  subtext1 = "#C7CDD5",
  subtext0 = "#AEB5BF",
  overlay2 = "#949CA8",
  overlay1 = "#808894",
  overlay0 = "#6C737E",
  surface2 = "#575D66",
  surface1 = "#444850",
  surface0 = "#3A3D43",
  base = "#121315",
  mantle = "#121315",
  crust = "#121315",

  visual = "#3A3D43",
  cursorline = "#232529",
  is_light = false,
}

M.latte = {
  rosewater = "#9C5141",
  flamingo = "#A7484A",
  pink = "#A9398E",
  mauve = "#8433EA",
  red = "#CC0536",
  maroon = "#C62139",
  peach = "#B14304",
  yellow = "#915905",
  green = "#1F7603",
  teal = "#047177",
  sky = "#046D99",
  sapphire = "#047081",
  blue = "#115AE8",
  lavender = "#4C5ACC",

  text = "#252A32",
  subtext1 = "#3B414B",
  subtext0 = "#4A515D",
  overlay2 = "#636C7A",
  overlay1 = "#717A87",
  overlay0 = "#808995",
  surface2 = "#9299A4",
  surface1 = "#A3AAB4",
  surface0 = "#BEC4CC",
  base = "#EEF0F3",
  mantle = "#EEF0F3",
  crust = "#EEF0F3",

  visual = "#ADB8C6",
  cursorline = "#D9DEE5",
  is_light = true,
}

---@param flavour? "mocha"|"latte"
function M.get(flavour)
  if flavour == "latte" or (flavour == nil and vim.o.background == "light") then
    return M.latte
  end

  return M.mocha
end

return M
