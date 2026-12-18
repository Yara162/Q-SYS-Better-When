-- Design-time checks on the built plugin: pages, About page and logo.
local script = arg[1] or "dist/BetterWhen.qplug"
local fails = 0
local function check(c, m) if c then print("PASS " .. m) else print("FAIL " .. m); fails = fails + 1 end end
dofile(script)
check(PluginInfo.Name == "Smart Spaces WI~Better When", "plugin in Smart Spaces WI folder")
check(PluginInfo.Id == "a7226a8e-3796-43cb-9aac-4dac306cce13", "Id unchanged")
local pages = GetPages({})
check(#pages == 2 and pages[1].name == "When" and pages[2].name == "About", "pages When, About")
local l1 = GetControlLayout({ page_index = { Value = 1 } })
check(l1["time.hhmm"] ~= nil and l1["active"] ~= nil, "page 1 has the When controls")
local l2, g2 = GetControlLayout({ page_index = { Value = 2 } })
check(next(l2) == nil, "About page has no controls")
local img, text = nil, {}
for _, g in ipairs(g2) do if g.Type == "Image" then img = g.Image end; if g.Text then text[#text + 1] = g.Text end end
check(img and #img > 1000 and img:sub(1, 4) == "iVBO", "About page has the PNG logo")
local all = table.concat(text, "\n")
check(all:find("Version " .. PluginInfo.Version, 1, true), "About shows version")
check(all:find("MIT License", 1, true) and all:find("github.com/Yara162/Q-SYS-Better-When", 1, true), "About shows license and repo")
for _, c in ipairs(GetControls({})) do
  if c.Name == "length" then check(c.ControlUnit == "Float", "length shown as a number, not hh:mm:ss") end
end
print(fails == 0 and "ALL PASS" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
