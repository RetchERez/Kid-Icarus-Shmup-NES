-- Are the thin platforms solid from every side? 3-1 from screen 6: stay at height Y pushing right, log the block under every probe Pit overlaps
local t, bad, push = 0, 0, 0; local E = os.getenv; local Y, TAG = tonumber(E('Y')), E('TAG'); local log = io.open('work/run/' .. TAG .. '.txt', 'w')
local function rd(a) return emu.read(a, emu.memType.nesMemory) end
local function poke(a, v) emu.write(a, v, emu.memType.nesMemory) end
emu.addEventCallback(function() local i = {b = true}; local y = rd(0x720); if t > 120 then i.right = t % 40 < 20; if y < Y - 1 then i.down = true elseif y > Y + 1 then i.up = true end end; emu.setInput(i, 0) end, emu.eventType.inputPolled)
local px
emu.addEventCallback(function() t = t + 1
  if t == 2 then poke(0xA0, tonumber(E('AREA'))); poke(0x130, (tonumber(E('STAGE')) - 1) % 256); poke(0xAB, 0x80) end
  if t < 150 then return end
  poke(0xAA, 4); if rd(0xAB) == 0 then poke(0xA6, 0x27) end
  local x = rd(0x723); if px and x < px then push = push + 1 end; px = x
  if t % 300 == 0 then local p = io.open(string.format('work/run/%s_%05d.png', TAG, t), 'wb'); p:write(emu.takeScreenshot()); p:close() end
  if t > 3400 or rd(0xAB) & 0x40 ~= 0 then log:write(string.format('t%d pushed back %d px, end x %d y %d AB=%02X screen %d\n', t, push, x, rd(0x720), rd(0xAB), rd(0x4D1))); log:close(); emu.stop() end
end, emu.eventType.endFrame)
