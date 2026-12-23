-- Death at a checkpoint: load AREA/STAGE, mark checkpoint CP as reached, end the life, press Start through the screens, look where the stage goes on
local E = os.getenv; local AREA, STAGE, CP, TAG = tonumber(E('AREA')), tonumber(E('STAGE')), tonumber(E('CP')), E('TAG')
local function rd(a) return emu.read(a, emu.memType.nesMemory) end
local function poke(a, v) emu.write(a, v, emu.memType.nesMemory) end
local t = 0; local log = io.open('work/run/' .. TAG .. '.txt', 'w')
emu.addEventCallback(function() local i = {}; if t > 420 and t < 1100 and t % 100 < 4 then i.start = true end; if t > 1150 then i.b = true end; emu.setInput(i, 0) end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  t = t + 1
  if t == 2 then poke(0xA0, AREA); poke(0x130, (STAGE - 1) % 256); poke(0xAB, 0x80) end
  if t == 200 then poke(0x6FFD, CP) end
  if t == 210 then poke(0xAB, 0x40) end
  if t % 100 == 0 then local p = io.open(string.format('work/run/%s_%05d.png', TAG, t), 'wb'); p:write(emu.takeScreenshot()); p:close()
    log:write(string.format('t%d A0=%d st=%d n=%d cut=%d cp=%d key=%d scr=%d pit=%d,%d AB=%02X 38=%02X\n', t, rd(0xA0), rd(0x130), rd(0x6106), rd(0x6FFE), rd(0x6FFD), rd(0x6FFC), rd(0x4D1), rd(0x723), rd(0x720), rd(0xAB), rd(0x38))) log:flush() end
  if t > 1500 then log:close(); emu.stop() end
end, emu.eventType.endFrame)
