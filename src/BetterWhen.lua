--[[
  Better When - Q-SYS plugin
  A drop-in replacement for the built-in "When" component.

  Same controls and pins as When:
    enable      Toggle        pin In/Out   event runs only while on
    active      LED           pin Out      on for "length" seconds when the event fires
    days.sun .. days.sat
                Toggles       pin In       days the event may run (all on by default)
    time        Text "HH:MM"  pin In       24-hour start time
    length      Float 0-10 s  pin In       how long "active" stays on

  Added, so a touch panel numeric keypad (no ":" key) can set the time:
    time.hhmm   Text          pin In       24-hour, digits only: 1900 = 7:00 PM
    time.list   Combo box     pin In       half-hour dropdown: 12:00 AM .. 11:30 PM
    next        Text          pin Out      next time it will fire, e.g. "Tue 18:30"
    status      Status        pin Out      OK, or why the last entry was refused

  time, time.hhmm and time.list all set the same start time; entering any
  one updates the other two. time and time.hhmm also accept 19:00, 830,
  7pm or 7:30 PM, so a keyboard works too.

  Made by YZ at the SmartSpaces programming department. Provided as-is, without warranty.
  Copyright (c) 2026 YZ, SmartSpaces. MIT License: see LICENSE, or the plugin's About page.
  Tested on a Core Nano (10.5.2).
  Source: https://github.com/Yara162/Q-SYS-Better-When
]]

PluginInfo = {
  Name = "Smart Spaces WI~Better When",
  Version = "1.1.0",
  BuildVersion = "1.1.0.0",
  -- Keep this Id: Designer matches placed instances to the installed plugin by Id.
  Id = "a7226a8e-3796-43cb-9aac-4dac306cce13",
  Author = "Smart Spaces WI",
  Description = "The When component with touch-panel-friendly time entry: 24-hour digits only (1900) for the numeric keypad, or a half-hour dropdown. Same controls and pins as When. MIT License.",
  ShowDebug = false,
}

function PageNames(props) return { "When", "About" } end

function GetPages(props)
  local pages = {}
  for _, name in ipairs(PageNames(props)) do pages[#pages + 1] = { name = name } end
  return pages
end

local DAYS = { "sun", "mon", "tue", "wed", "thu", "fri", "sat" } -- os.date wday 1..7
local DAY_LABELS = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }

function GetColor(props) return { 236, 140, 170 } end

function GetPrettyName(props) return "Better When" end

function GetProperties() return {} end

function GetPins(props) return {} end

function RectifyProperties(props) return props end

function GetComponents(props) return {} end

function GetWiring(props) return {} end

function GetControls(props)
  local ctrls = {
    { Name = "enable", ControlType = "Button", ButtonType = "Toggle", Count = 1, UserPin = true, PinStyle = "Both" },
    { Name = "active", ControlType = "Indicator", IndicatorType = "Led", Count = 1, UserPin = true, PinStyle = "Output" },
    { Name = "time", ControlType = "Text", Count = 1, UserPin = true, PinStyle = "Input" },
    { Name = "time.hhmm", ControlType = "Text", Count = 1, UserPin = true, PinStyle = "Input" },
    { Name = "time.list", ControlType = "Text", Count = 1, UserPin = true, PinStyle = "Input" },
    -- "Float", not "Seconds": the Seconds unit shows as hh:mm:ss, so 0.1 s read 00:00:00
    { Name = "length", ControlType = "Knob", ControlUnit = "Float", Min = 0, Max = 10, DefaultValue = 0.1,
      Count = 1, UserPin = true, PinStyle = "Input" },
    { Name = "next", ControlType = "Indicator", IndicatorType = "Text", Count = 1, UserPin = true, PinStyle = "Output" },
    { Name = "status", ControlType = "Indicator", IndicatorType = "Status", Count = 1, UserPin = true, PinStyle = "Output" },
    -- Hidden: set to 1 after the first run so defaults are applied only once
    { Name = "initialized", ControlType = "Knob", ControlUnit = "Integer", Min = 0, Max = 1, Count = 1,
      UserPin = false, PinStyle = "None" },
  }
  for i, d in ipairs(DAYS) do
    table.insert(ctrls, 2 + i, { Name = "days." .. d, ControlType = "Button", ButtonType = "Toggle", Count = 1,
      UserPin = true, PinStyle = "Input" })
  end
  return ctrls
end

-- The SmartSpaces logo on a white card (PNG, base64), filled in by tools/build_qplug.sh from
-- assets/smartspaces-logo-card.png.
ABOUT_LOGO = ABOUT_LOGO or ""

local function aboutLayout()
  local graphics = {}
  local pad, panel_w = 8, 400
  table.insert(graphics, { Type = "Label", Text = "BETTER WHEN FOR Q-SYS", Position = { pad, 6 },
    Size = { panel_w - 2 * pad, 20 }, FontSize = 13, IsBold = true, HTextAlign = "Center" })
  local logo_w, logo_h = 232, 116
  if ABOUT_LOGO ~= "" then
    table.insert(graphics, { Type = "Image", Image = ABOUT_LOGO,
      Position = { math.floor((panel_w - logo_w) / 2), 36 }, Size = { logo_w, logo_h } })
  end
  local lines = {
    { "Version " .. PluginInfo.Version, true },
    { "Made by YZ at the SmartSpaces programming department.", false },
    { "", false },
    { "Provided as-is, without warranty of any kind.", false },
    { "MIT License: free to use, change and share, as long as the", false },
    { "copyright notice and licence text stay with it.", false },
    { "Copyright (c) 2026 YZ, SmartSpaces", false },
    { "", false },
    { "github.com/Yara162/Q-SYS-Better-When", false },
  }
  local y = 36 + logo_h + 14
  for _, line in ipairs(lines) do
    table.insert(graphics, { Type = "Label", Text = line[1], Position = { pad, y }, Size = { panel_w - 2 * pad, 16 },
      FontSize = line[2] and 12 or 10, IsBold = line[2], HTextAlign = "Center" })
    y = y + 18
  end
  return {}, graphics
end

function GetControlLayout(props)
  local page_index = props and props["page_index"] and props["page_index"].Value or 1
  if PageNames(props)[page_index] == "About" then return aboutLayout() end
  local layout, graphics = {}, {}
  local pink = { 255, 150, 190 }
  local lx, lw, cx = 8, 104, 116 -- label x, label width, control x

  local function label(text, y, h)
    table.insert(graphics, { Type = "Text", Text = text, Position = { lx, y }, Size = { lw, h or 18 },
      FontSize = 12, HTextAlign = "Right" })
  end

  label("Enable", 8)
  layout["enable"] = { PrettyName = "Enable", Style = "Button", Color = pink, Position = { cx, 9 }, Size = { 36, 16 } }

  label("Active", 30)
  layout["active"] = { PrettyName = "Active", Style = "Led", Color = { 220, 0, 0 }, Position = { cx + 10, 31 }, Size = { 16, 16 } }

  label("Days", 52)
  for i, d in ipairs(DAYS) do
    layout["days." .. d] = { PrettyName = "Days " .. DAY_LABELS[i], Style = "Button", Legend = DAY_LABELS[i],
      Color = pink, FontSize = 11, Position = { cx + (i - 1) * 38, 52 }, Size = { 36, 36 } }
  end

  label("Time (HH:MM)", 96)
  layout["time"] = { PrettyName = "Time", Style = "Text", Position = { cx, 96 }, Size = { 64, 18 }, FontSize = 12 }

  label("Time (HHMM)", 118)
  layout["time.hhmm"] = { PrettyName = "Time HHMM", Style = "Text", Position = { cx, 118 }, Size = { 64, 18 }, FontSize = 12 }

  label("Time List", 140)
  layout["time.list"] = { PrettyName = "Time List", Style = "ComboBox", Position = { cx, 140 }, Size = { 96, 18 }, FontSize = 12 }

  label("Length (s)", 162)
  layout["length"] = { PrettyName = "Length", Style = "Text", Position = { cx, 162 }, Size = { 64, 18 }, FontSize = 12 }

  label("Next", 184)
  layout["next"] = { PrettyName = "Next", Style = "Text", Position = { cx, 184 }, Size = { 266, 18 }, FontSize = 12 }

  label("Status", 206)
  layout["status"] = { PrettyName = "Status", Style = "Text", Position = { cx, 206 }, Size = { 266, 18 }, FontSize = 11 }

  return layout, graphics
end

------------------------------------------------------------------------
-- Time helpers (global so the tests can reach them)
------------------------------------------------------------------------
function BW_format24(mins) return string.format("%02d:%02d", mins // 60, mins % 60) end

function BW_formatHHMM(mins) return string.format("%02d%02d", mins // 60, mins % 60) end

function BW_format12(mins)
  local h, m = mins // 60, mins % 60
  local h12 = h % 12
  if h12 == 0 then h12 = 12 end
  return string.format("%d:%02d %s", h12, m, h < 12 and "AM" or "PM")
end

-- Text -> minutes after midnight, or nil if it is not a valid time.
--   Digits only:  "7" or "19" = hour,  "830" = 8:30,  "1900" = 19:00
--   With colon:   "8:30", "19:00"
--   AM/PM:        "7pm", "7:30 PM", "730pm", "12am" = 0:00
function BW_parse(s)
  if s == nil then return nil end
  s = tostring(s):upper():gsub("%s+", ""):gsub("%.", "")
  if s == "" then return nil end

  local ampm
  local body, suffix = s:match("^(.-)([AP])M?$")
  if body then s, ampm = body, suffix end

  local h, m
  local a, b = s:match("^(%d%d?):(%d%d)$")
  if a then
    h, m = tonumber(a), tonumber(b)
  elseif s:match("^%d+$") then
    if #s <= 2 then h, m = tonumber(s), 0
    elseif #s == 3 then h, m = tonumber(s:sub(1, 1)), tonumber(s:sub(2, 3))
    elseif #s == 4 then h, m = tonumber(s:sub(1, 2)), tonumber(s:sub(3, 4))
    else return nil end
  else
    return nil
  end

  if m > 59 then return nil end
  if ampm then
    if h < 1 or h > 12 then return nil end
    h = h % 12 + (ampm == "P" and 12 or 0)
  end
  if h > 23 then return nil end
  return h * 60 + m
end

function BW_choices()
  local t = {}
  for mins = 0, 24 * 60 - 1, 30 do t[#t + 1] = BW_format12(mins) end
  return t
end

------------------------------------------------------------------------
-- Runtime
------------------------------------------------------------------------
if Controls then
  local C = Controls
  BW = { time = nil, lastMinute = nil, error = nil }

  local function dayOn(wday) return C["days." .. DAYS[wday]].Boolean end

  -- Push BW.time out to all three time controls
  local function showTime()
    if BW.time == nil then
      C["time"].String, C["time.hhmm"].String, C["time.list"].String = "", "", ""
    else
      C["time"].String = BW_format24(BW.time)
      C["time.hhmm"].String = BW_formatHHMM(BW.time)
      -- Off-grid times (0815) still show in the box, just not as a choice
      C["time.list"].String = BW_format12(BW.time)
    end
  end

  -- Next firing after the current minute, within the coming week
  function BW_next(t)
    if BW.time == nil then return nil end
    local nowMins = t.hour * 60 + t.min
    for offset = 0, 7 do
      local wday = (t.wday - 1 + offset) % 7 + 1
      if dayOn(wday) and (offset > 0 or BW.time > nowMins) then
        return DAY_LABELS[wday] .. " " .. BW_format24(BW.time)
      end
    end
    return nil
  end

  function BW_update()
    local t = os.date("*t")
    local n = BW_next(t)
    if not C["enable"].Boolean then C["next"].String = "Disabled"
    else C["next"].String = n or "Not scheduled" end

    if BW.error then
      C["status"].Value, C["status"].String = 1, BW.error -- Compromised
    elseif BW.time == nil then
      C["status"].Value, C["status"].String = 1, "Time not set"
    else
      C["status"].Value, C["status"].String = 0, ""
    end
  end

  local pulseTimer = Timer.New()
  pulseTimer.EventHandler = function()
    pulseTimer:Stop()
    C["active"].Boolean = false
  end

  function BW_fire()
    pulseTimer:Stop()
    C["active"].Boolean = true
    local len = C["length"].Value
    if len > 0 then pulseTimer:Start(len)
    else Timer.CallAfter(function() C["active"].Boolean = false end, 0) end
  end

  -- Every second; fires once in the minute the event is due
  function BW_tick()
    local t = os.date("*t")
    local key = string.format("%d-%d-%d %d:%d", t.year, t.month, t.day, t.hour, t.min)
    if key == BW.lastMinute then return end
    BW.lastMinute = key
    if C["enable"].Boolean and BW.time == t.hour * 60 + t.min and dayOn(t.wday) then
      BW_fire()
    end
    BW_update()
  end

  local function setTime(mins)
    BW.time, BW.error = mins, nil
    showTime()
    BW_update()
  end

  -- time and time.hhmm: free text
  local function onText(c)
    local raw = c.String
    if raw == nil or raw:match("^%s*$") then return setTime(nil) end
    local mins = BW_parse(raw)
    if mins then return setTime(mins) end
    BW.error = string.format('"%s" is not a time; use HHMM, e.g. 1900', raw)
    print("Better When: " .. BW.error)
    showTime() -- put the last good time back
    BW_update()
  end
  C["time"].EventHandler = onText
  C["time.hhmm"].EventHandler = onText

  C["time.list"].Choices = BW_choices()
  C["time.list"].EventHandler = function(c)
    local mins = BW_parse(c.String)
    if mins then setTime(mins) end
  end

  C["enable"].EventHandler = BW_update
  for _, d in ipairs(DAYS) do C["days." .. d].EventHandler = BW_update end

  -- First run after the plugin is dropped in: When's defaults
  if C["initialized"].Value ~= 1 then
    C["enable"].Boolean = true
    for _, d in ipairs(DAYS) do C["days." .. d].Boolean = true end
    C["length"].Value = 0.1
    C["initialized"].Value = 1
  end

  -- "time" (HH:MM) is the saved copy; fall back to the other two
  BW.time = BW_parse(C["time"].String) or BW_parse(C["time.hhmm"].String) or BW_parse(C["time.list"].String)
  C["active"].Boolean = false
  showTime()

  BW_ticker = Timer.New()
  BW_ticker.EventHandler = BW_tick
  BW_ticker:Start(1)
  BW_tick()
end
