-- The final stage: fly right with fire held (health kept full), follow the biggest target, log Medusa and the ending. ENV: TAG, LAST, SHOT
local E = os.getenv; local TAG, LAST, SHOT = E('TAG'), tonumber(E('LAST')), tonumber(E('SHOT'))
local function rd(a) return emu.read(a, emu.memType.nesMemory) end
local function poke(a, v) emu.write(a, v, emu.memType.nesMemory) end
local t, done, dmg = 0, false, 0; local log = io.open('work/run/' .. TAG .. '.txt', 'w'); local lastbank
emu.addEventCallback(function()
  local i = {}
  if t > 150 then
    i.b = true; local y = rd(0x720)
    if rd(0xA0) == 8 then
      local x = rd(0x723); if t < 5600 then if t % 8 < 6 then i.right = true end elseif x < 60 then i.right = true elseif x > 80 and t % 60 < 40 then i.left = true elseif t % 60 == 50 then i.right = true end
      local goal = 100 + math.floor(50 * math.sin(t / 90))
      if y < goal - 3 then i.down = true elseif y > goal + 3 then i.up = true end
    end
  end
  emu.setInput(i, 0)
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  if done then return end; t = t + 1
  if t == 2 then poke(0xA0, 7); poke(0x130, 2); poke(0xAB, 0x80); return end
  if t < 60 then return end
  if rd(0xA0) == 8 then if rd(0xA6) < 0x27 then dmg = dmg + 0x27 - rd(0xA6) end; poke(0xAA, 4); poke(0xA6, 0x27) end
  if t == 7500 and rd(0x7C5) > 2 then poke(0x7C5, 2) end
  if t == 5000 then poke(0xC9, 50) end
  if t % SHOT == 0 then
    local p = io.open(string.format('work/run/%s_%05d.png', TAG, t), 'wb'); p:write(emu.takeScreenshot()); p:close()
    local s = string.format('t%d A0=%02X 3A=%02X AB=%02X 1A=%02X FD=%02X C9=%d 6B=%02X 47=%02X pit=%d,%d st=%02X dmg=%d obj', t, rd(0xA0), rd(0x3A), rd(0xAB), rd(0x1A), rd(0xFD), rd(0xC9), rd(0x6B), rd(0x47), rd(0x723), rd(0x720), rd(0x721), dmg)
    for x = 0x60, 0xFC, 4 do if rd(0x701 + x) ~= 0 and rd(0x700 + x) < 0xF0 then s = s .. string.format(' %02X:%02X@%d,%d', x, rd(0x701 + x), rd(0x703 + x), rd(0x700 + x)) end end
    log:write(s .. '\n'); log:flush()
  end
  if t > LAST then done = true; log:close(); emu.stop() end
end, emu.eventType.endFrame)
