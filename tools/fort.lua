-- Fortress tests from the saved start. ENV: AREA 3/5/7, ROOM = hex room to enter through the start room's right door, TAG, LAST, SHOT, MODE boss|none, HOLD
local E = os.getenv
local AREA, TAG, LAST, SHOT = tonumber(E('AREA')), E('TAG'), tonumber(E('LAST') or '1500'), tonumber(E('SHOT') or '100')
local ROOM = tonumber(E('ROOM') or '-1', 16); if not E('ROOM') then ROOM = nil end
local function rd(a) return emu.read(a, emu.memType.nesMemory) end
local function poke(a, v) emu.write(a, v, emu.memType.nesMemory) end
local done
local MODE2 = E('MODE') == 'boss' or E('MODE') == 'none'
local t, inroom, t0, hits, dmg, lag = 0, false, 0, 0, 0, 0
local log = io.open('work/run/' .. TAG .. '.txt', 'w')
emu.addEventCallback(function()
  local i = {}
  if t > 100 then
    i.b = true
    if not inroom and AREA == 5 and MODE2 then              -- Hewdraw's room opens only on its right side: ladder down, then left
      local x, y = rd(0x723), rd(0x720)
      if rd(0x46) == 0x1B then
        if x < 122 then i.right = true elseif x > 126 then i.left = true else i.down = true end
        if x > 60 and y < 160 then i.down = true end
      else
        cnt = (cnt or 0) + 1
        if cnt > 150 and rd(0x46) ~= 0x2F and x < 90 then poke(0x46, 0x2F) end
        if y < 118 then i.down = true elseif y > 122 then i.up = true end
        i.left = true
      end
    elseif not inroom then
      if rd(0x720) < 118 then i.down = true elseif rd(0x720) > 122 then i.up = true end
      i.right = true
    else
      local u, x, y = t - t0, rd(0x723), rd(0x720)
      if E('MODE') == 'boss' then
        local bx, by                                    -- aim: stay level with the boss, 80 px away, facing it
        for s = 0xF0, 0x60, -4 do if rd(0x701 + s) // 8 == 16 and rd(0x700 + s) < 0xE0 and rd(0x703 + s) > 8 then bx, by = rd(0x703 + s), rd(0x700 + s) end end
        if bx then
          local gx = bx > 128 and bx - 80 or bx + 80
          if y < by - 3 then i.down = true elseif y > by + 3 then i.up = true end
          if u % 24 < 2 then if bx > x then i.right = true else i.left = true end
          elseif x < gx - 6 then i.right = true elseif x > gx + 6 then i.left = true end
        elseif rd(0xAB) == 0 and u > 1200 then i.right = true end
      elseif E('HOLD') then for w in E('HOLD'):gmatch('%w+') do i[w] = true end end
    end
  end
  emu.setInput(i, 0)
end, emu.eventType.inputPolled)
local area0
emu.addEventCallback(function()
  t = t + 1
  if t == 2 then poke(0xA0, AREA - 1); poke(0x130, 2); poke(0xAB, 0x80); return end
  if t < 60 then return end
  if done then return end
  local h = rd(0xA6); if h < 0x27 then hits = hits + 1; dmg = dmg + 0x27 - h end
  poke(0xAA, 4); poke(0xA6, 0x27)
  if ROOM and not inroom and AREA ~= 5 and rd(0x723) > 150 and rd(0x723) < 225 then poke(0x46, ROOM - 1) end
  if ROOM and not inroom and rd(0x46) == ROOM then inroom = true; t0 = t end
  if E('WEAK') and inroom and t - t0 == 500 then poke(0x6B, tonumber(E('WEAK'))) end
  if t % SHOT == 0 then
    local p = io.open(string.format('work/run/%s_%05d.png', TAG, t), 'wb'); p:write(emu.takeScreenshot()); p:close()
    local s = string.format('t%d hp=%d A0=%02X room=%02X 47=%02X 3A=%02X 6F=%02X AB=%02X pit=%d,%d st=%02X A5=%02X hits=%d dmg=%d obj', t, rd(0x6B), rd(0xA0), rd(0x46), rd(0x47), rd(0x3A), rd(0x6F), rd(0xAB), rd(0x723), rd(0x720), rd(0x721), rd(0xA5), hits, dmg)
    for x = 0x60, 0xFC, 4 do if rd(0x701 + x) ~= 0 and rd(0x700 + x) < 0xF0 then s = s .. string.format(' %02X:%d@%d,%d', x, rd(0x701+x) // 8, rd(0x703 + x), rd(0x700 + x)) end end
    log:write(s .. '\n'); log:flush()
  end
  if t > LAST or (t > 200 and rd(0xA0) ~= AREA and rd(0xAB) == 0 and SHOT > 0 and (function() area0 = (area0 or 0) + 1; return area0 > 200 end)()) then log:write('END A0=' .. rd(0xA0) .. '\n'); log:close(); done = true; emu.stop() end
end, emu.eventType.endFrame)
