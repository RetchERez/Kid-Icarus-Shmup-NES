local f = 0
emu.addEventCallback(function() local i = {}; if (f >= 240 and f < 244) or (f >= 394 and f < 398) then i.start = true end; emu.setInput(i, 0) end, emu.eventType.inputPolled)
emu.addEventCallback(function() f = f + 1 end, emu.eventType.endFrame)
