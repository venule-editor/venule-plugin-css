-- What the commands of venule-css do. Each function in `css` belongs to an entry in plugin.toml.
local css = {}

local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
local function count(n, one) return n .. " " .. one .. (n == 1 and "" or "s") end
local function add(list, x) list[#list + 1] = x end
local function clamp(x, a, z) return math.max(a, math.min(z, x)) end
local function round(x, digits) local k = 10 ^ (digits or 0) return math.floor(x * k + 0.5) / k end
-- A number without zeros that say nothing: 0.5, not 0.500.
local function num(x, digits)
  local s = string.format("%." .. (digits or 0) .. "f", round(x, digits))
  if s:find(".", 1, true) then s = s:gsub("0+$", ""):gsub("%.$", "") end
  return s == "-0" and "0" or s
end

-- Colours ----------------------------------------------------------------------
-- A colour is red, green and blue from 0 to 1, and how much it covers.

local names = {
  black = "000000", white = "ffffff", red = "ff0000", green = "008000", blue = "0000ff", yellow = "ffff00", orange = "ffa500",
  purple = "800080", gray = "808080", grey = "808080", silver = "c0c0c0", maroon = "800000", olive = "808000", lime = "00ff00",
  aqua = "00ffff", cyan = "00ffff", teal = "008080", navy = "000080", fuchsia = "ff00ff", magenta = "ff00ff", pink = "ffc0cb",
  brown = "a52a2a", gold = "ffd700", tomato = "ff6347", coral = "ff7f50", salmon = "fa8072", crimson = "dc143c", indigo = "4b0082",
  violet = "ee82ee", orchid = "da70d6", plum = "dda0dd", khaki = "f0e68c", beige = "f5f5dc", ivory = "fffff0", lavender = "e6e6fa",
  turquoise = "40e0d0", skyblue = "87ceeb", steelblue = "4682b4", royalblue = "4169e1", rebeccapurple = "663399", slategray = "708090",
  whitesmoke = "f5f5f5", gainsboro = "dcdcdc", lightgray = "d3d3d3", darkgray = "a9a9a9", dimgray = "696969",
}

local function from_hex(s)
  if #s == 3 or #s == 4 then s = s:gsub(".", "%0%0") end
  if #s ~= 6 and #s ~= 8 then return end
  local function part(i) return tonumber(s:sub(i, i + 1), 16) / 255 end
  return { part(1), part(3), part(5), #s == 8 and part(7) or 1 }
end

local function to_linear(c) return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4 end
local function from_linear(c) return c <= 0.0031308 and c * 12.92 or 1.055 * c ^ (1 / 2.4) - 0.055 end
local function cube_root(x) return x < 0 and -((-x) ^ (1 / 3)) or x ^ (1 / 3) end

local function from_hsl(h, s, l)
  h = (h % 360) / 30
  local a = s * math.min(l, 1 - l)
  local function f(n) local k = (n + h) % 12 return l - a * math.max(-1, math.min(k - 3, 9 - k, 1)) end
  return f(0), f(8), f(4)
end

local function to_hsl(c)
  local r, g, b = c[1], c[2], c[3]
  local top, low = math.max(r, g, b), math.min(r, g, b)
  local l, d = (top + low) / 2, top - low
  if d < 1e-9 then return 0, 0, l end
  local h = top == r and (g - b) / d % 6 or top == g and (b - r) / d + 2 or (r - g) / d + 4
  return h * 60, d / (1 - math.abs(2 * l - 1)), l
end

local function from_oklch(l, c, h)
  local a, b = c * math.cos(math.rad(h)), c * math.sin(math.rad(h))
  local x = (l + 0.3963377774 * a + 0.2158037573 * b) ^ 3
  local y = (l - 0.1055613458 * a - 0.0638541728 * b) ^ 3
  local z = (l - 0.0894841775 * a - 1.2914855480 * b) ^ 3
  return from_linear(4.0767416621 * x - 3.3077115913 * y + 0.2309699292 * z),
    from_linear(-1.2684380046 * x + 2.6097574011 * y - 0.3413193965 * z),
    from_linear(-0.0041960863 * x - 0.7034186147 * y + 1.7076147010 * z)
end

local function to_oklch(c)
  local r, g, b = to_linear(c[1]), to_linear(c[2]), to_linear(c[3])
  local x = cube_root(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
  local y = cube_root(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
  local z = cube_root(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
  local a, d = 1.9779984951 * x - 2.4285922050 * y + 0.4505937099 * z, 0.0259040371 * x + 0.7827717662 * y - 0.8086757660 * z
  local chroma = math.sqrt(a * a + d * d)
  return 0.2104542553 * x + 0.7936177850 * y - 0.0040720468 * z, chroma, chroma < 1e-4 and 0 or math.deg(math.atan2(d, a)) % 360
end

-- The parts of `rgb(…)`: numbers, and whether each one is a percentage.
local function from_call(name, inside)
  local n, of = {}, {}
  for word in inside:gsub("[,/]", " "):gmatch("%S+") do
    local x, unit = word:match("^([%+%-]?[%d%.]+)([%a%%]*)$")
    if word == "none" then x, unit = "0", "" end
    if not tonumber(x) or not ({ [""] = true, ["%"] = true, deg = true, turn = true, rad = true })[unit] then return end
    x = tonumber(x)
    if unit == "turn" then x = x * 360 elseif unit == "rad" then x = math.deg(x) end
    add(n, x)
    add(of, unit == "%")
  end
  if #n < 3 or #n > 4 then return end
  local alpha = n[4] and clamp(of[4] and n[4] / 100 or n[4], 0, 1) or 1
  local r, g, b
  if name == "rgb" then
    r, g, b = of[1] and n[1] / 100 or n[1] / 255, of[2] and n[2] / 100 or n[2] / 255, of[3] and n[3] / 100 or n[3] / 255
  elseif name == "hsl" then
    r, g, b = from_hsl(n[1], clamp(n[2] / 100, 0, 1), clamp(n[3] / 100, 0, 1))
  else
    r, g, b = from_oklch(of[1] and n[1] / 100 or n[1], of[2] and n[2] * 0.004 or n[2], n[3])
  end
  return { r, g, b, alpha }
end

-- Every way to write `c`. One that a screen may not show has no hex, rgb or hsl that is exact.
local function ways(c)
  local alpha = c[4] < 1 and " / " .. num(c[4] * 100, 1) .. "%" or ""
  local l, chroma, hue = to_oklch(c)
  local s = { r = clamp(c[1], 0, 1), g = clamp(c[2], 0, 1), b = clamp(c[3], 0, 1) }
  local shown = { s.r, s.g, s.b }
  local h, sat, light = to_hsl(shown)
  local function byte(x) return math.floor(x * 255 + 0.5) end
  local hex = string.format("#%02x%02x%02x", byte(s.r), byte(s.g), byte(s.b)) .. (c[4] < 1 and string.format("%02x", byte(c[4])) or "")
  return {
    hex,
    "rgb(" .. byte(s.r) .. " " .. byte(s.g) .. " " .. byte(s.b) .. alpha .. ")",
    "hsl(" .. num(h) .. " " .. num(sat * 100, 1) .. "% " .. num(light * 100, 1) .. "%" .. alpha .. ")",
    "oklch(" .. num(l * 100, 2) .. "% " .. num(chroma, 4) .. " " .. num(hue, 2) .. alpha .. ")",
  }
end

-- All colours in a line, with their columns.
local function colours_in(line)
  local found = {}
  for at, hex, stop in line:gmatch("()#(%x+)()") do
    local c = not line:sub(stop, stop):match("[%w_%-]") and from_hex(hex)
    if c then add(found, { at = at, stop = stop, colour = c }) end
  end
  for at, name, inside, stop in line:gmatch("()%f[%w](%a+)(%b())()") do
    name = name:lower():gsub("^(%a%a%a)a$", "%1")
    local c = (name == "rgb" or name == "hsl" or name == "oklch") and from_call(name, inside:sub(2, -2))
    if c then add(found, { at = at, stop = stop, colour = c }) end
  end
  for at, word, stop in line:gmatch("()%f[%w%-_%.#$@](%a+)%f[^%w%-_]()") do
    local hex = names[word:lower()]
    -- `red` in `.red` or `red:` is a name of something else.
    if hex and not line:sub(stop):match("^%s*[:(]") then add(found, { at = at, stop = stop, colour = from_hex(hex) }) end
  end
  table.sort(found, function(a, b) return a.at < b.at end)
  return found
end

function css.colour(file)
  local cur = file:cursor()
  local line = file:line(cur.row)
  local here
  -- The one under the cursor, or else the next one in the line, or the last.
  for _, x in ipairs(colours_in(line)) do
    here = x
    if cur.col < x.stop then break end
  end
  if not here then return ven.say("There is no colour in this line") end
  local old, items = line:sub(here.at, here.stop - 1), {}
  for _, way in ipairs(ways(here.colour)) do if way ~= old:lower() then add(items, way) end end
  ven.pick("Write " .. old .. " as", items, function(way)
    file:edit({ row = cur.row, col = here.at, end_row = cur.row, end_col = here.stop, text = way })
  end)
end

-- Classes ----------------------------------------------------------------------

-- The class under the cursor, or the first one in the line.
local function class_here(file)
  local cur = file:cursor()
  local first
  for at, name, stop in file:line(cur.row):gmatch("()%.(%-?[%a_][%w_%-]*)()") do
    first = first or name
    if cur.col >= at and cur.col < stop then return name end
  end
  return first
end

function css.uses(file)
  local name = class_here(file)
  if not name then return ven.say("There is no class in this line") end
  local places, items = {}, {}
  for _, kind in ipairs({ "html", "vue", "jsx", "tsx", "svelte", "astro", "php", "js", "ts" }) do
    for _, path in ipairs(ven.find("**/*." .. kind)) do
      local text = #places < 200 and ven.read(path)
      if text and text:find(name, 1, true) then
        local row = 0
        for line in (text .. "\n"):gmatch("(.-)\r?\n") do
          row = row + 1
          local from = 1
          while true do
            local a, z = line:find(name, from, true)
            if not a then break end
            from = z + 1
            -- In quotes, or in a row of classes. `.name` is a rule, as in the <style> of a component.
            if not line:sub(a - 1, a - 1):match("[%w_%-%.]") and not line:sub(z + 1, z + 1):match("[%w_%-]") and line:match("class") then
              add(places, { path, row, a })
              add(items, { title = path .. ":" .. row, note = trim(line):sub(1, 120) })
              break
            end
          end
        end
      end
    end
  end
  if #places == 0 then return ven.say("Nothing uses the class " .. name) end
  if #places == 1 then return ven.open(places[1][1], places[1][2], places[1][3]) end
  ven.pick("Uses of ." .. name, items, function(item)
    for i, x in ipairs(items) do if x.title == item.title then return ven.open(places[i][1], places[i][2], places[i][3]) end end
  end)
end

-- Stylelint --------------------------------------------------------------------

local going

function css.check(file)
  local tool = "node_modules/.bin/stylelint"
  if not ven.exists(tool) then return ven.say("There is no Stylelint in this project", "bad") end
  if going then ven.stop(going) end
  ven.say("Checking…")
  local mine
  mine = ven.run({ tool, "**/*.{css,scss,less,vue}", "--formatter", "json", "--allow-empty-input", beside = true }, function(result)
    if going ~= mine then return end
    going = nil
    if result.code == -1 then return ven.say("The check was stopped", "bad") end
    -- Newer versions print the list to the other output.
    local list = ven.json(result.out:match("%[.*%]") or "") or ven.json(result.err:match("%[.*%]") or "")
    if not list then
      ven.panel("Stylelint", trim(result.out .. "\n" .. result.err))
      return ven.say("Stylelint did not work", "bad")
    end
    local problems, errors = {}, 0
    for _, f in ipairs(list) do
      for _, w in ipairs(f.warnings or {}) do
        if w.severity == "error" then errors = errors + 1 end
        add(problems, { path = f.source, row = w.line, col = w.column, end_col = w.endLine == w.line and w.endColumn or nil, message = w.text, level = w.severity == "error" and "error" or "warning" })
      end
    end
    ven.problems("stylelint", problems)
    if #problems == 0 then return ven.say("No problems", "good") end
    ven.say(count(#problems, "problem") .. ". Space d lists them", errors > 0 and "bad" or nil)
  end)
  going = mine
end

return css
