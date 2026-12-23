-- Bonus rooms: in AREA/STAGE 0 ask for each door kind of KINDS in turn, look at the room, fly to its door on the right, check the return
local E = os.getenv; local AREA, TAG = tonumber(E('AREA')), E('TAG')
local K = {}; for k in E('KINDS'):gmatch('%x+') do K[#K + 1] = tonumber(k, 16) end
local function rd(a) return emu.read(a, emu.memType.nesMemory) end
local function poke(a, v) emu.write(a, v, emu.memType.nesMemory) end
local t, u, n, walk, inroom, done = 0, 0, 1, 0, false, false
local log = io.open('work/run/' .. TAG .. '.txt', 'w')
local function shot(s) local p = io.open(string.format('work/run/%s_%02d%03d.png', TAG, n, s), 'wb'); p:write(emu.takeScreenshot()); p:close() end
emu.addMemoryCallback(function() if inroom then walk = walk + 1 end end, emu.callbackType.exec, 0xCFA9)   -- the walking move
emu.addEventCallback(function()
  local i = {}
  if inroom and u > 60 then
    local x, y = rd(0x723), rd(0x720)
    if u < 200 then i.left = u % 60 < 30; i.up = u % 40 < 20; i.down = not i.up; i.b = true
    else i.b = u % 40 < 20; i.right = true; if y > 156 then i.up = true elseif y < 150 then i.down = true end; if u > 500 then i.up = u % 120 < 60; i.down = not i.up end end
  end
  emu.setInput(i, 0)
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  if done then return end
  t = t + 1
  if t == 2 then poke(0xA0, AREA); poke(0x130, 0xFF); poke(0xAB, 0x80); return end
  if t < 200 then return end
  poke(0xAA, 4); poke(0xA6, 0x27); if rd(0x14A) < 50 then poke(0x14A, 0x99) end
  local fl = rd(0x12F) == 3
  if not inroom then
    if fl and u == 0 then poke(0x6FB4, K[n]) end
    u = u + 1
    if not fl then inroom = true; u = 0; walk = 0 elseif u > 120 then log:write(string.format('%02X did not open\n', K[n])); n = n + 1; u = 0 end
  else
    u = u + 1
    if u == 90 or u == 180 or u == 330 then shot(u) end
    if fl then log:write(string.format('%02X ok: back after %d frames, walking calls %d\n', K[n], u, walk)); log:flush(); shot(999); inroom = false; u = -60; n = n + 1
    elseif u > 900 then log:write(string.format('%02X NOT LEFT pit %d,%d 3A=%02X walking %d\n', K[n], rd(0x723), rd(0x720), rd(0x3A), walk)); shot(998); done = true; log:close(); emu.stop(); return end
  end
  if n > #K then done = true; log:close(); emu.stop() end
end, emu.eventType.endFrame)
