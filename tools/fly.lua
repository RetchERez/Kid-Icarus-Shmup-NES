-- Fly a solver route (work/routes/W-S_N.txt) in the real game. ENV: R=W-S_N, SPAN=screens to fly (then stop), SHOT=every n frames
local E = os.getenv
local R = E('R'); local W, S, N = R:match('(%d)-(%d)_(%d+)'); W, S, N = tonumber(W), tonumber(S), tonumber(N)
local AREA, STAGE, SPAN, SHOT = W * 2, S - 1, tonumber(E('SPAN') or '4'), tonumber(E('SHOT') or '0')
local function rd(a) return emu.read(a, emu.memType.nesMemory) end
local function poke(a, v) emu.write(a, v, emu.memType.nesMemory) end
local rf = io.open('work/routes/' .. R .. '.txt'); local sx, sy, np, nt = rf:read('n', 'n', 'n', 'n')
local P = {}; for i = 1, np + nt do local x, y = rf:read('n', 'n'); P[i] = {x, y} end; rf:close()
local log = io.open('work/run/fly_' .. R .. '.txt', 'w')
local t, tail, lag, hits, dmg, lastF, crush, done, hitlog, stall, lastcam, maxobj, rooms = 0, 0, 0, 0, 0, -1, 0, nil, '', 0, -1, 0, 0
local lagat, lagk = {}, {}
local lastA6, ready, scenes = 0x27, false, 0
local function cam() return (rd(0x1B) - 1) * 256 + rd(0xFE) end
local function cut()
  if rd(0xA0) ~= AREA or rd(0x130) ~= STAGE then return end
  poke(0x6107, sx); poke(0x6108, sy); ready = true
  if N == 0 then return end
  local n, sl = rd(0x6106), rd(0x6100) + 256 * rd(0x6101)
  for i = 0, (n - N + 1) * 2 + 1 do poke(sl + i, rd(sl + i + 2 * N)) end
  for i = 0, 39 - N do poke(0x6130 + i, rd(0x6130 + i + N)); poke(0x6158 + i, rd(0x6158 + i + N)) end
  poke(0x6106, n - N)
  local o, w = 0x6180, 0x6180
  while rd(o + 1) ~= 0xFF do
    if rd(o + 1) >= N then for k = 0, 5 do poke(w + k, rd(o + k)) end; poke(w + 1, rd(w + 1) - N); w = w + 6 end
    o = o + 6
  end
  poke(w, 0xFF); poke(w + 1, 0xFF)
end
emu.addMemoryCallback(cut, emu.callbackType.exec, 0x9E46)
emu.addMemoryCallback(function() if ready then crush = crush + 1; hitlog = hitlog .. string.format(' DEATH t%d scr%.1f pit%d,%d', t, N + cam() / 256, rd(0x723), rd(0x720)) end end, emu.callbackType.exec, 0xDA6D)
emu.addEventCallback(function()
  local i = {}
  if ready and rd(0x12F) == 3 then
    local c = math.max(0, cam()) // 4; local g
    if c + 1 >= np then tail = math.min(nt, tail + 0.25); g = nt > 0 and P[np + math.max(1, math.floor(tail))] or P[np] else g = P[math.min(np, c + 2)] end
    if E('WOB') then g = {g[1] + math.max(0, math.floor(52 * math.sin(t / 55))), g[2]} end   -- for footage: push forward now and then
    local x, y = rd(0x723), rd(0x720)
    if x < g[1] - 1 then i.right = true elseif x > g[1] + 1 then i.left = true end
    if y < g[2] - 1 then i.down = true elseif y > g[2] + 1 then i.up = true end
    i.b = true
  end
  emu.setInput(i, 0)
end, emu.eventType.inputPolled)
local function finish(why)
  if lag > 15 then for k, v in pairs(lagat) do hitlog = hitlog .. string.format(' lag%d@%.2f', v, k / 4) end; for k, v in pairs(lagk) do if v > 3 then hitlog = hitlog .. ' [' .. k .. ']x' .. v end end end
  log:write(string.format('%s %s frames=%d hits=%d dmg=%d deaths=%d lag=%d maxobj=%d rooms=%d%s\n', R, why, t, hits, dmg, crush, lag, maxobj, rooms, hitlog)); log:close(); emu.stop(); done = true
end
emu.addEventCallback(function()
  if done then return end
  t = t + 1
  if t == 2 then poke(0xA0, AREA); poke(0x130, (STAGE - 1) % 256); poke(0xAB, 0x80); return end
  if not ready then if t > 400 then finish('NOT STARTED') end; return end
  local h = rd(0xA6); local fl = rd(0x12F) == 3
  if fl and h < 0x27 and rd(0x721) % 16 ~= 0 then
    if t > 60 and h < 0x27 then hits = hits + 1; dmg = dmg + 0x27 - h; hitlog = hitlog .. string.format(' -%d@%.1f(%d,%d)', 0x27 - h, N + cam() / 256, rd(0x723), rd(0x720)) end
  end
  if crush == 0 then poke(0xAA, 4); poke(0xA6, 0x27) end
  if not fl and lastcam ~= -2 then rooms = rooms + 1; lastcam = -2 elseif fl then lastcam = 0 end
  local F = rd(0x6FB3); if fl and lastF >= 0 and F == lastF and rd(0x6FA0) == 1 then lag = lag + 1; lagat[math.floor(N * 4 + cam() / 64)] = (lagat[math.floor(N * 4 + cam() / 64)] or 0) + 1; local c = {}; for x = 0x60, 0xF0, 16 do if rd(0x701 + x) ~= 0 then c[#c + 1] = rd(0x701 + x) // 8 end end; lagk[table.concat(c, ',')] = (lagk[table.concat(c, ',')] or 0) + 1 end; lastF = F
  local n = 0; for x = 0x60, 0xF0, 16 do if rd(0x701 + x) ~= 0 and rd(0x701 + x) // 8 ~= 15 then n = n + 1 end end; if fl and n > maxobj and n <= 10 then maxobj = n end
  if SHOT > 0 and t % SHOT == 0 then local p = io.open(string.format('work/run/fly_%s_%05d.png', R, t), 'wb'); p:write(emu.takeScreenshot()); p:close() end
  if rd(0xA0) ~= AREA or rd(0x130) ~= STAGE then return finish('EXIT REACHED -> area ' .. rd(0xA0) .. ' stage ' .. rd(0x130)) end
  if crush > 0 and t > 60 then stall = stall + 1; if stall > 30 then return finish('DIED') end end
  if fl and cam() >= SPAN * 256 and np > SPAN * 64 then return finish('span done') end
  if t > (SPAN + 2) * 560 + 300 then return finish('TIME OUT at screen ' .. N + cam() / 256 .. ' pit ' .. rd(0x723) .. ',' .. rd(0x720)) end
end, emu.eventType.endFrame)
