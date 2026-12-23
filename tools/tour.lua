-- Fly a tour (work/routes/tour_NAME_PART.txt: exits to take, one per room) through a fortress of the real game. ENV: AREA, R = NAME_PART, TAG
local E = os.getenv; local AREA, TAG = tonumber(E('AREA')), E('TAG')
local moves = {}; for w in io.open('work/routes/tour_' .. E('R') .. '.txt'):read('a'):gmatch('%a+') do moves[#moves + 1] = w end
local function rd(a) return emu.read(a, emu.memType.nesMemory) end
local function poke(a, v) emu.write(a, v, emu.memType.nesMemory) end
local path, pi, stuck, plans = nil, 1, 0, 0
local STEP = {left = -1, right = 1, up = -8, down = 8}
local t, n, u, room, done, hits, walk = 0, 1, 0, 0x1B, false, 0, 0
local log = io.open('work/run/' .. TAG .. '.txt', 'w')
local next_, goal, B = nil, nil, nil
emu.addMemoryCallback(function() if t > 150 then walk = walk + 1 end end, emu.callbackType.exec, 0xCFA9)
local function plan()
  local k = 0x7011 + (rd(0x1A) & 1) * 2; local base = rd(k) + 256 * rd(k + 1)         -- the page the game itself reads ($8B0B)
  local off = (-rd(0xFD)) & 15; OFF = off; B = {}
  for r = 0, 14 do for x = 0, 15 do
    local a = ((base + rd(0xFD) + r * 16 + off) & 0xFFF0) + x; while a >= 0x6E0 do a = a - 0x1E0 end
    B[r * 16 + x] = r < 13 and rd(a) or 0
  end end
end
local function T(x, y) y = y - OFF; y = y < 0 and 0 or y; return B[(y >> 4) * 16 + ((x & 255) >> 4)] or 0 end
local function S(x, y) local v = T(x, y); return v >= 0x50 and v < 0x70 end
local function D(x, y) return T(x, y) >= 0x50 end
local function spots(m)
  local g = {}
  for y = 0, 14 do
    if m == 'left' and B[y * 16] == 0x2A then g[#g + 1] = {18, y * 16 + 8 + OFF} end
    if m == 'right' and B[y * 16 + 15] == 0x2A then g[#g + 1] = {228, y * 16 + 8 + OFF} end
    if m == 'down' and y >= 10 then for x = 0, 14 do if B[y * 16 + x] == 0x68 then g[#g + 1] = {x * 16 + 12, y * 16 - 8 + OFF} end end end
  end
  if m == 'up' then for x = 0, 14 do if B[x] == 0x2E or B[16 + x] == 0x2E then for y = 24, 64 do
    if not S(x * 16 + 16, y - 15) and not D(x * 16 + 12, y + 7) and not D(x * 16 + 20, y + 7) then g[#g + 1] = {x * 16 + 12, y}; break end end end end end
  return g
end
local function search(m)                                -- from the exit backwards is not symmetric, so forwards from Pit until an exit spot
  local g = spots(m); local x0, y0 = rd(0x723), rd(0x720); local s = y0 * 256 + x0
  -- cheapest way: cells closer than 3 px to a wall cost 8 instead of 1
  local tc = {}
  local function cost(x, y)
    local k = y * 256 + x; local v = tc[k]; if v then return v end
    v = (S(x + 13, y) or S(x - 5, y) or S(x + 10, y - 7) or S(x - 2, y - 7) or S(x + 4, y - 19) or S(x + 1, y - 16) or S(x + 7, y - 16)
      or D(x + 11, y + 8) or D(x - 3, y + 8) or D(x + 8, y + 11) or D(x, y + 11)) and 8 or 1
    tc[k] = v; return v
  end
  local from, dist, buck, c0, top = {[s] = s}, {[s] = 0}, {[0] = {s}}, 0, 0
  while c0 <= top do
    local l = buck[c0]; local i = 1
    while l and i <= #l do
      local c = l[i]; i = i + 1
      if dist[c] == c0 then
        local x, y = c & 255, c >> 8
        for _, p in ipairs(g) do if math.abs(p[1] - x) <= 1 and math.abs(p[2] - y) <= 2 then
          local path = {}; while c ~= s do path[#path + 1] = c; c = from[c] end
          local r = {}; for j = #path, 1, -1 do r[#r + 1] = path[j] end; return r
        end end
        local function go(nx, ny)
          local k = ny * 256 + nx; local d = c0 + cost(nx, ny)
          if not dist[k] or d < dist[k] then dist[k] = d; from[k] = c; buck[d] = buck[d] or {}; buck[d][#buck[d] + 1] = k; if d > top then top = d end end
        end
        if x < 246 and not S(x + 10, y) and not S(x + 7, y - 7) then go(x + 1, y) end
        if x > 6 and not S(x - 2, y) and not S(x + 1, y - 7) then go(x - 1, y) end
        if y < 200 and not D(x + 8, y + 8) and not D(x, y + 8) then go(x, y + 1) end
        if y > 17 and not S(x + 4, y - 16) then go(x, y - 1) end
      end
    end
    buck[c0] = nil; c0 = c0 + 1
  end
end
local dir = {}
local function pic(k) local p = io.open(string.format('work/run/%s_%05d.png', TAG, t), 'wb'); p:write(emu.takeScreenshot()); p:close() end
emu.addEventCallback(function() emu.setInput(dir, 0) end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  if done then return end
  t = t + 1
  if t == 2 then poke(0xA0, AREA - 1); poke(0x130, 2); poke(0xAB, 0x80); return end
  if t < 160 then return end
  if rd(0xA6) < 0x27 then hits = hits + 1 end
  poke(0xAA, 4); poke(0xA6, 0x27); poke(0x3C, 0)
  dir = {}; u = u + 1
  if rd(0x46) ~= room then
    local want = room + STEP[moves[n]]
    if rd(0x46) ~= want then log:write(string.format('WRONG room %02X, wanted %02X\n', rd(0x46), want)); n = 1e9 end
    room = rd(0x46); n = n + 1; u = 0; path = nil; plans = 0; log:write(string.format('%d %02X t%d\n', n, room, t)); log:flush()
  end
  if n > #moves then log:write(n < 1e9 and 'TOUR DONE hits=' .. hits .. ' walk=' .. walk .. ' t=' .. t .. '\n' or 'FAILED\n'); log:close(); done = true; emu.stop(); return end
  if u < 8 or rd(0x3A) % 16 ~= 5 or rd(0x721) ~= 0x81 then path = nil; dir[moves[n]] = true; if u < 900 then return end; u = 1501 end
  local x, y = rd(0x723), rd(0x720)
  if u > 1070 and u < 1100 and u % 3 == 0 then local d = ''; for k in pairs(dir) do d = d .. k .. ' ' end
    log:write(string.format('  u%d pit %d,%d in %02X 16=%02X 1C=%02X 1D=%02X D3 %02X %02X %02X %02X %02X %02X %02X path %s pi %d next %s\n', u, x, y, rd(0x721), rd(0x16), rd(0x1C), rd(0x1D), rd(0x4D3), rd(0x4D4), rd(0x4D5), rd(0x4D6), rd(0x4D7), rd(0x4D8), rd(0x4D9), path and #path or 'none', pi, path and path[pi] and (path[pi] & 255) .. ',' .. (path[pi] >> 8) or '-')) end
  if u > 1100 then pic(); log:write(string.format('STUCK room %02X exit %s pit %d,%d 3A=%02X st=%02X plans %d\n', room, moves[n], x, y, rd(0x3A), rd(0x721), plans)); log:close(); done = true; emu.stop(); return end
  if not path then plan(); path = search(moves[n]); pi = 1; stuck = 0; plans = plans + 1; if not path then if plans > 20 then u = 1501 end return end end
  while pi <= #path do local px, py = path[pi] & 255, path[pi] >> 8
    local f = path[pi + 1]
    if (px == x and py == y) or (math.abs(px - x) + math.abs(py - y) <= 1 and not (S(px + 10, y) or S(px - 2, y) or S(x + 4, py - 16) or D(px + 8, y + 8) or D(px, y + 8))) then pi = pi + 1 else break end end
  dir.b = t % 40 < 20
  if pi > #path then dir[moves[n]] = true; stuck = stuck + 1; if stuck > 90 then path = nil end; return end
  local px, py = path[pi] & 255, path[pi] >> 8
  -- one pixel off: tap for a frame and wait to see it (holding overshoots, the input is a frame late)
  local tap = t % 3 == 0
  local q = path[pi + 5]; local qx = q and (q & 255) or px
  if math.abs(px - x) > 1 or tap or (qx - px) * (px - x) > 3 then if px > x then dir.right = true elseif px < x then dir.left = true end end
  if (math.abs(py - y) > 1 or tap or ((q and q >> 8 or py) - py) * (py - y) > 3) then if py > y then dir.down = true elseif py < y then dir.up = true end end
  if math.abs(px - x) + math.abs(py - y) > 12 then path = nil end
  stuck = stuck + 1; if stuck % 60 == 59 then if lastp == y * 256 + x then path = nil end; lastp = y * 256 + x end
end, emu.eventType.endFrame)
