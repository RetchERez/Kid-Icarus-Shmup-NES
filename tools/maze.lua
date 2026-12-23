-- Dump the collision map of every room of fortress AREA (rooms FROM..TO): the game reloads the room when $46 and $3A are set
local E = os.getenv; local AREA, TAG, A, B = tonumber(E('AREA')), E('TAG'), tonumber(E('FROM')), tonumber(E('TO'))
local function rd(a) return emu.read(a, emu.memType.nesMemory) end
local function poke(a, v) emu.write(a, v, emu.memType.nesMemory) end
local t, r, u, done = 0, A - 1, 0, false; local log = io.open('work/run/' .. TAG .. '.txt', 'w')
emu.addEventCallback(function()
  if done then return end
  t = t + 1
  if t == 2 then poke(0xA0, AREA - 1); poke(0x130, 2); poke(0xAB, 0x80); return end
  if t < 150 then return end
  poke(0xAA, 4); poke(0xA6, 0x27); u = u + 1
  if u == 1 then
    repeat r = r + 1 until r > B or rd(0x70AF + 2 * r) ~= 0
    if r > B then done = true; log:close(); emu.stop(); return end
    poke(0x46, r); poke(0x47, 1); poke(0x3A, 0x12); poke(0x723, 0x80); poke(0x720, 0x40)
  end
  if u > 20 and rd(0x3A) % 16 == 5 or u > 200 then
    local s = string.format('%02X %02X %02X %d', r, rd(0x70AF + 2 * r), rd(0x70B0 + 2 * r), u)
    for b = 0, 255 do s = s .. string.format(' %02X', rd(0x500 + b)) end
    for b = 0, 255 do s = s .. string.format(' %02X', rd(0x600 - 16 + b)) end
    log:write(s .. '\n'); log:flush(); u = 0
  end
end, emu.eventType.endFrame)
