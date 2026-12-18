-- Mock Q-SYS runtime for BetterWhen.qplug
-- Run: lua5.3 tests/test_betterwhen.lua [src/BetterWhen.lua | dist/BetterWhen.qplug]
local script = arg[1] or "src/BetterWhen.lua"
local fails = 0
local function check(cond, msg)
  if cond then print("PASS " .. msg) else print("FAIL " .. msg); fails = fails + 1 end
end

-- Clock: Tue 2026-12-15 08:29:00  (wday 3)
local clock = { year = 2026, month = 12, day = 15, hour = 8, min = 29, sec = 0, wday = 3 }
local realDate = os.date
os.date = function(fmt, ...)
  if fmt == "*t" then local c = {}; for k, v in pairs(clock) do c[k] = v end; return c end
  return realDate(fmt, ...)
end
local function setClock(wday, day, h, m) clock.wday, clock.day, clock.hour, clock.min = wday, day, h, m end

-- Timers
local timers, deferred = {}, {}
Timer = {
  New = function()
    local t = { running = false, interval = nil }
    function t:Start(i) self.running = true; self.interval = i end
    function t:Stop() self.running = false end
    timers[#timers + 1] = t
    return t
  end,
  CallAfter = function(f, d) deferred[#deferred + 1] = f end,
}
local function runDeferred() local d = deferred; deferred = {}; for _, f in ipairs(d) do f() end end

-- Design-time functions first (Controls not defined yet)
dofile(script)
local ctrlDefs = GetControls({})
local layout = GetControlLayout({})
local names = {}
for _, c in ipairs(ctrlDefs) do names[c.Name] = c end
for _, n in ipairs({ "enable", "active", "days.sun", "days.mon", "days.tue", "days.wed", "days.thu", "days.fri",
  "days.sat", "time", "length" }) do
  check(names[n] ~= nil and names[n].UserPin, "When-compatible control + pin: " .. n)
end
check(names["active"].PinStyle == "Output", "active is an output pin")
check(names["enable"].PinStyle == "Both", "enable pin is in/out")
check(ctrlDefs[3].Name == "days.sun" and ctrlDefs[9].Name == "days.sat", "days in Sun..Sat order")
for n, c in pairs(names) do
  if c.UserPin then check(layout[n] ~= nil, "layout has " .. n) end
end

-- Runtime
local transitions = {}
Controls = {}
for n in pairs(names) do
  Controls[n] = { Boolean = false, Value = 0, String = "", Choices = {} }
end
Controls["active"] = { Value = 0, String = "" }
setmetatable(Controls["active"], {
  __newindex = function(t, k, v) rawset(t, "_" .. k, v); if k == "Boolean" then transitions[#transitions + 1] = v end end,
  __index = function(t, k) return rawget(t, "_" .. k) end,
})
Controls["active"].Boolean = false
transitions = {}

local function edit(name, s) Controls[name].String = s; Controls[name].EventHandler(Controls[name]) end
local function tickAt(wday, day, h, m) setClock(wday, day, h, m); BW_tick() end

dofile(script)

-- Defaults on first run
check(Controls["enable"].Boolean, "enable on by default")
local allDays = true
for _, d in ipairs({ "sun", "mon", "tue", "wed", "thu", "fri", "sat" }) do allDays = allDays and Controls["days." .. d].Boolean end
check(allDays, "all days on by default")
check(math.abs(Controls["length"].Value - 0.1) < 1e-9, "length 100 ms by default")
check(Controls["initialized"].Value == 1, "initialized flag set")
check(#Controls["time.list"].Choices == 48, "48 half-hour choices")
check(Controls["time.list"].Choices[1] == "12:00 AM" and Controls["time.list"].Choices[2] == "12:30 AM"
  and Controls["time.list"].Choices[25] == "12:00 PM" and Controls["time.list"].Choices[48] == "11:30 PM", "choice labels")
check(Controls["status"].Value == 1 and Controls["status"].String == "Time not set", "status: time not set")

-- Parser
local cases = {
  { "1900", 19 * 60 }, { "0830", 8 * 60 + 30 }, { "830", 8 * 60 + 30 }, { "7", 7 * 60 }, { "19", 19 * 60 },
  { "0", 0 }, { "0000", 0 }, { "2359", 23 * 60 + 59 }, { "19:00", 19 * 60 }, { "8:30", 8 * 60 + 30 },
  { "7pm", 19 * 60 }, { "7:30 PM", 19 * 60 + 30 }, { "730pm", 19 * 60 + 30 }, { "12am", 0 }, { "12:30 PM", 12 * 60 + 30 },
  { "12:00 AM", 0 }, { " 1900 ", 19 * 60 }, { "7 p.m.", 19 * 60 },
  { "2400", nil }, { "1960", nil }, { "12345", nil }, { "13pm", nil }, { "0am", nil }, { "abc", nil }, { "19:5", nil },
  { "", nil },
}
for _, c in ipairs(cases) do
  check(BW_parse(c[1]) == c[2], string.format("parse %q -> %s", c[1], tostring(c[2])))
end

-- Keypad entry fills all three
edit("time.hhmm", "830")
check(Controls["time"].String == "08:30", "hhmm 830 -> time 08:30")
check(Controls["time.hhmm"].String == "0830", "hhmm normalized to 0830")
check(Controls["time.list"].String == "8:30 AM", "list shows 8:30 AM")
check(Controls["status"].Value == 0, "status OK")
check(Controls["next"].String == "Tue 08:30", "next = Tue 08:30")

-- Dropdown fills all three
edit("time.list", "6:30 PM")
check(Controls["time"].String == "18:30" and Controls["time.hhmm"].String == "1830", "list 6:30 PM -> 18:30 / 1830")

-- When-style HH:MM in the original time control
edit("time", "8:30")
check(Controls["time"].String == "08:30" and Controls["time.list"].String == "8:30 AM", "time 8:30 normalized")

-- Keypad digits typed into the HH:MM control also work
edit("time", "1900")
check(Controls["time"].String == "19:00", "digits in time control -> 19:00")
edit("time", "0830")

-- Bad entry: refused, last good time restored, status says why
edit("time.hhmm", "2575")
check(Controls["time.hhmm"].String == "0830" and Controls["time"].String == "08:30", "bad entry reverts")
check(Controls["status"].Value == 1 and Controls["status"].String:find("2575"), "status names bad entry")
edit("time.hhmm", "0830")
check(Controls["status"].Value == 0, "good entry clears error")

-- Off-grid time shows in the dropdown box anyway
edit("time.hhmm", "0815")
check(Controls["time.list"].String == "8:15 AM", "off-grid 8:15 AM shown")
edit("time.hhmm", "0830")

-- Firing
transitions = {}
tickAt(3, 15, 8, 29)
check(#transitions == 0, "no fire at 08:29")
tickAt(3, 15, 8, 30)
check(Controls["active"].Boolean == true, "active on at 08:30")
local pulse = timers[1]
check(pulse.running and math.abs(pulse.interval - 0.1) < 1e-9, "pulse timer started for length")
pulse.EventHandler()
check(Controls["active"].Boolean == false and not pulse.running, "active off after length")
check(#transitions == 2, "one pulse")
BW_tick() -- same minute again
check(#transitions == 2, "fires once per minute")
check(Controls["next"].String == "Wed 08:30", "next moves to Wed")

-- Day off
Controls["days.wed"].Boolean = false; Controls["days.wed"].EventHandler(Controls["days.wed"])
check(Controls["next"].String == "Thu 08:30", "next skips Wed")
transitions = {}
tickAt(4, 16, 8, 30)
check(#transitions == 0, "no fire on deselected day")

-- Disabled
Controls["enable"].Boolean = false; Controls["enable"].EventHandler(Controls["enable"])
check(Controls["next"].String == "Disabled", "next shows Disabled")
tickAt(5, 17, 8, 30)
check(#transitions == 0, "no fire while disabled")
Controls["enable"].Boolean = true

-- Length 0 -> instant pulse
Controls["length"].Value = 0
tickAt(6, 18, 8, 30)
check(Controls["active"].Boolean == true and #deferred == 1, "length 0 sets active, defers reset")
runDeferred()
check(Controls["active"].Boolean == false, "length 0 pulse ends")

-- Week wrap: Sat after the time -> next is Sun
Controls["length"].Value = 2
tickAt(7, 19, 9, 0)
check(Controls["next"].String == "Sun 08:30", "next wraps to Sun")

-- Only one day on and it's already passed today -> next week same day
for _, d in ipairs({ "sun", "mon", "tue", "wed", "thu", "fri" }) do Controls["days." .. d].Boolean = false end
BW_update()
check(Controls["next"].String == "Sat 08:30", "next is same day next week")

-- Clearing the time
edit("time.hhmm", "")
check(Controls["time"].String == "" and Controls["time.list"].String == "", "clear empties all three")
check(Controls["next"].String == "Not scheduled", "next not scheduled when time empty")

-- Restart keeps saved values, does not reapply defaults
Controls["time"].String = "18:30"
Controls["days.sun"].Boolean = false
Controls["length"].Value = 5
dofile(script)
check(Controls["days.sun"].Boolean == false and Controls["length"].Value == 5, "restart keeps user values")
check(Controls["time.hhmm"].String == "1830" and Controls["time.list"].String == "6:30 PM", "restart restores time to all three")

print(fails == 0 and "ALL PASS" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
