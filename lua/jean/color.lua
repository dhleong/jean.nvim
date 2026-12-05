local M = {}

---@param color number
---@return number[] r, g, b
local function rgb(color)
  return { math.floor(color / 65536) % 256, math.floor(color / 256) % 256, color % 256 }
end

---@param channels number[]
---@return number
local function pack(channels)
  local function clamp(v)
    return math.max(0, math.min(255, math.floor(v + 0.5)))
  end
  return clamp(channels[1]) * 65536 + clamp(channels[2]) * 256 + clamp(channels[3])
end

---@param a number
---@param b number
---@param t number fraction of the way from `a` to `b`
---@return number
local function mix(a, b, t)
  local x, y = rgb(a), rgb(b)
  return pack({ x[1] + (y[1] - x[1]) * t, x[2] + (y[2] - x[2]) * t, x[3] + (y[3] - x[3]) * t })
end

---@param color number
---@return number 0 (black) to 1 (white)
local function luminance(color)
  local c = rgb(color)
  return (0.2126 * c[1] + 0.7152 * c[2] + 0.0722 * c[3]) / 255
end

local RESPONSE_EQUAL_DIFF = 10
local RESPONSE_MIN_DARKEN = 0.08
local RESPONSE_FG_MIX = 0.08

---@param name string
---@return table
local function resolved_hl(name)
  return vim.api.nvim_get_hl(0, { name = name, link = false })
end

---Background of agent output, derived from the colorscheme: a split from NormalFloat toward
---ColorColumn on light themes, a step darker than Normal and NormalFloat on dark ones
---@return number
function M.response_bg()
  local dark = vim.o.background == 'dark'
  local normal, float, column = resolved_hl('Normal'), resolved_hl('NormalFloat'), resolved_hl('ColorColumn')
  local n = normal.bg or (dark and 0x000000 or 0xffffff)
  local f = float.bg or n
  local fg = normal.fg or (dark and 0xffffff or 0x000000)
  if luminance(f) > 0.5 then
    if column.bg then
      local a, b = rgb(f), rgb(column.bg)
      if math.max(math.abs(a[1] - b[1]), math.abs(a[2] - b[2]), math.abs(a[3] - b[3])) >= RESPONSE_EQUAL_DIFF then
        return mix(f, column.bg, 0.5)
      end
    end
    return mix(f, fg, RESPONSE_FG_MIX)
  end
  local base = luminance(n) < luminance(f) and n or f
  local a, b, c = rgb(n), rgb(f), rgb(base)
  local out = {}
  for i = 1, 3 do
    out[i] = c[i] - math.max(math.abs(a[i] - b[i]), c[i] * RESPONSE_MIN_DARKEN)
  end
  return pack(out)
end

return M
