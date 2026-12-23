-- Which music each stage asks for ($0385 writes). ENV: AREA, STAGE, TAG
local E = os.getenv; local AREA, STAGE, TAG = tonumber(E('AREA')), tonumber(E('STAGE')), E('TAG'); local t, s = 0, ''
local function rd(a) return emu.read(a, emu.memType.nesMemory) end
local function poke(a, v) emu.write(a, v, emu.memType.nesMemory) end
emu.addMemoryCallback(function(a, v) if t > 3 and v ~= 0 and #s < 200 then s = s .. string.format(' %02X@A0=%02X', v, rd(0xA0)) end end, emu.callbackType.write, 0x0385)
emu.addEventCallback(function() t = t + 1
  if t == 2 then if AREA % 2 == 0 and AREA < 8 then poke(0xA0, AREA); poke(0x130, (STAGE - 1) % 256) else poke(0xA0, AREA - 1); poke(0x130, 2) end; poke(0xAB, 0x80) end
  if t == 260 then local f = io.open('work/run/' .. TAG .. '.txt', 'w'); f:write(string.format('A0=%02X 130=%d 12F=%d music%s\n', rd(0xA0), rd(0x130), rd(0x12F), s)); f:close(); emu.stop() end
end, emu.eventType.endFrame)
