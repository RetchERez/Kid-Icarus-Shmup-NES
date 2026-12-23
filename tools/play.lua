-- Warp the built game to AREA ($A0) / STAGE and record. ENV: TAG AREA STAGE GOD LAST EVERY BOT(weave) HOLD
local E = os.getenv
local TAG, AREA, STAGE = E('TAG'), tonumber(E('AREA')), tonumber(E('STAGE') or '0')
local LAST, EVERY = tonumber(E('LAST') or '1500'), tonumber(E('EVERY') or '150')
local GOD = E('GOD') ~= '0'
local f, t = 0, -1
local log = io.open('work/run/' .. TAG .. '.txt', 'w')
local function rd(a) return emu.read(a, emu.memType.nesMemory) end
local function poke(a, v) emu.write(a, v, emu.memType.nesMemory) end
local WARP = tonumber(E('WARP') or '1020')
-- SCREEN=n: when the stage's data has been copied, cut the first n screens off it, so a run starts in the middle
local SCREEN = tonumber(E('SCREEN') or '0')
local function cut()
  if SCREEN == 0 or t < 0 or rd(0x6106) == 0 then return end
  local n, sl = rd(0x6106), rd(0x6100) + 256 * rd(0x6101)
  for i = 0, (n - SCREEN + 1) * 2 + 1 do poke(sl + i, rd(sl + i + 2 * SCREEN)) end
  for i = 0, 39 - SCREEN do poke(0x6130 + i, rd(0x6130 + i + SCREEN)); poke(0x6158 + i, rd(0x6158 + i + SCREEN)) end
  poke(0x6106, n - SCREEN)
  local o, w = 0x6180, 0x6180
  while rd(o + 1) ~= 0xFF do
    if rd(o + 1) >= SCREEN then for k = 0, 5 do poke(w + k, rd(o + k)) end; poke(w + 1, rd(w + 1) - SCREEN); w = w + 6 end
    o = o + 6
  end
  poke(w, 0xFF); poke(w + 1, 0xFF)
end
emu.addEventCallback(function()
  local i = {}
  if (f >= 240 and f < 244) or (f >= 394 and f < 398) then i.start = true end
  if t > 60 then i.b = (E('NOFIRE') == nil)
    local h = E('HOLD'); if h then for w in h:gmatch('%w+') do i[w] = true end end
    local c = t % 256
    if E('BOT') == 'weave' then i.up = c < 100; i.down = c >= 128 and c < 228 end
  end
  emu.setInput(i, 0)
end, emu.eventType.inputPolled)
if SCREEN > 0 then emu.addMemoryCallback(function() if rd(0xA0) == AREA and rd(0x130) == STAGE then cut() end end, emu.callbackType.exec, 0x9E46) end
emu.addEventCallback(function()
  f = f + 1
  if f > 450 and GOD then poke(0xAA, 4); poke(0xA6, 0x27) end
  if f == WARP then
    if E('NOWARP') then elseif AREA % 2 == 0 and AREA < 8 then poke(0xA0, AREA); poke(0x130, (STAGE - 1) % 256) else poke(0xA0, AREA - 1); poke(0x130, 2) end
    if not E('NOWARP') then poke(0xAB, 0x80) end; t = 0
  elseif t >= 0 then t = t + 1 end
  if t >= 0 and t % EVERY == 0 then
    local p = io.open(string.format('work/run/%s_%05d.png', TAG, t), 'wb'); p:write(emu.takeScreenshot()); p:close()
    local s = string.format('t%d A0=%02X 130=%d 12F=%d BE=%d scr=%d.%02X pit=%d,%d A5=%02X A6=%02X/%d AB=%02X mus=%02X pc=%04X obj', t, rd(0xA0), rd(0x130), rd(0x12F), rd(0xBE), rd(0x4D1), rd(0xFD), rd(0x723), rd(0x720), rd(0xA5), rd(0xA6), rd(0xAA), rd(0xAB), rd(0x385), emu.getState()['cpu.pc'])
    for x = 0x60, 0xFC, 4 do if rd(0x700 + x + 1) ~= 0 and rd(0x700 + x) < 0xF0 then s = s .. string.format(' %02X:%d@%d,%d', x, rd(0x701+x) // 8, rd(0x703 + x), rd(0x700 + x)) end end
    log:write(s .. '\n'); log:flush()
  end
  if t > LAST then log:close(); emu.stop() end
end, emu.eventType.endFrame)
