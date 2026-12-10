-- SC-DOS V0.3 Mesen testRunner
-- Boot banner, ] prompt, HELP / VER / HOME / SYNTAX ERROR, CHR integrity

local ok, top_err = pcall(function()
  local RAM = emu.memType.nesInternalRam
  local PPU = emu.memType.nesPpuMemory
  local CPU = emu.memType.nesMemory

  local ROOT = os.getenv("ROOT") or "."
  local function find_sym(name)
    local mf = assert(io.open(ROOT .. "/build/sc-dos.map", "r"), "cannot open map")
    for line in mf:lines() do
      for s, hex in line:gmatch("([%w_]+)%s+([0-9A-Fa-f]+)%s+RLA") do
        if s == name then mf:close(); return tonumber(hex, 16) end
      end
    end
    mf:close()
    error("symbol not found: " .. name)
  end

  -- keyboard_get is: jsr keyboard_get_nb / beq / rts — resolve get_nb from JSR operand
  local KBD_GET = find_sym("keyboard_get")
  assert(emu.read(KBD_GET, CPU) == 0x20, "expected JSR at keyboard_get")
  local KBD_NB = emu.read(KBD_GET + 1, CPU) + emu.read(KBD_GET + 2, CPU) * 256
  local KBD_RTS = nil
  for off = 0, 64 do
    if emu.read(KBD_NB + off, CPU) == 0x60 then
      KBD_RTS = KBD_NB + off
      break
    end
  end
  assert(KBD_RTS, "could not locate keyboard_get_nb RTS")
  local LDA_PC = KBD_RTS - 2
  assert(emu.read(LDA_PC, CPU) == 0xA5, "expected LDA zp before RTS")
  local K_RESULT = emu.read(LDA_PC + 1, CPU)

  local chr_snap = nil
  local keys_queue = {}
  local function enqueue(str)
    for i = 1, #str do keys_queue[#keys_queue + 1] = str:byte(i) end
  end

  local frame, cooldown, stage, failures = 0, 0, 0, 0
  local booted, wait_until = false, 0

  local function row(r)
    local t = {}
    for c = 0, 31 do
      local b = emu.read(0x2000 + r * 32 + c, PPU)
      t[#t + 1] = (b >= 0x20 and b <= 0x7E) and string.char(b)
        or (b == 0x7F and "_" or string.format("[%02X]", b))
    end
    return table.concat(t)
  end

  local function screen_has(pat)
    for r = 0, 29 do
      if row(r):find(pat, 1, true) then return r, row(r) end
    end
    return nil
  end

  local function check(cond, msg)
    if cond then
      print("PASS: " .. msg)
    else
      print("FAIL: " .. msg)
      failures = failures + 1
    end
  end

  local function check_ppu_integrity(tag)
    local chr_diff, attr_bad, cur_cnt = 0, 0, 0
    for a = 0, 0x1FFF do
      if emu.read(a, PPU) ~= chr_snap[a] then chr_diff = chr_diff + 1 end
    end
    for a = 0x23C0, 0x23FF do
      if emu.read(a, PPU) ~= 0 then attr_bad = attr_bad + 1 end
    end
    for a = 0x2000, 0x23BF do
      if emu.read(a, PPU) == 0x7F then cur_cnt = cur_cnt + 1 end
    end
    check(chr_diff == 0, tag .. " CHR-RAM intact (diff=" .. chr_diff .. ")")
    check(attr_bad == 0, tag .. " attributes zero (bad=" .. attr_bad .. ")")
    check(cur_cnt <= 1, tag .. " at most 1 cursor tile (cnt=" .. cur_cnt .. ")")
  end

  emu.addMemoryCallback(function()
    if booted and cooldown == 0 and #keys_queue > 0 then
      local ch = table.remove(keys_queue, 1)
      emu.write(K_RESULT, ch, RAM)
      cooldown = 2
    end
  end, emu.callbackType.exec, LDA_PC, LDA_PC)

  emu.addEventCallback(function()
    local ok2, err2 = pcall(function()
      frame = frame + 1
      if cooldown > 0 then cooldown = cooldown - 1 end

      if not booted and frame == 40 then
        chr_snap = {}
        for a = 0, 0x1FFF do chr_snap[a] = emu.read(a, PPU) end
        check(row(0):find("SC-DOS V0.3", 1, true) ~= nil, "boot banner SC-DOS V0.3")
        check(row(1):find("[A9]SPAGHETTI COMPUTER", 1, true) ~= nil, "boot ©SPAGHETTI COMPUTER")
        check(row(2):find("]", 1, true) ~= nil, "] prompt on row 2")
        check_ppu_integrity("boot")
        booted = true
        stage = 1
        enqueue("HELP\r")
        enqueue("VER\r")
        enqueue("FOO\r")
        wait_until = frame + 180
      elseif stage == 1 and #keys_queue == 0 and frame >= wait_until then
        check(screen_has("HOME HELP VER") ~= nil, "HELP lists commands")
        check(screen_has("SC-DOS V0.3") ~= nil, "VER shows version")
        check(screen_has("SYNTAX ERROR") ~= nil, "FOO -> SYNTAX ERROR")
        check_ppu_integrity("after HELP/VER/FOO")
        stage = 2
        enqueue("HOME\r")
        wait_until = frame + 90
      elseif stage == 2 and #keys_queue == 0 and frame >= wait_until then
        check(row(0):find("]", 1, true) ~= nil, "HOME clears; ] on row 0")
        check(row(1):match("^%s*$") ~= nil or row(1):find("_", 1, true), "HOME: row 1 empty/cursor")
        check_ppu_integrity("after HOME")
        stage = 3
        enqueue("CATALOG\rTYPE README\rBLOAD DEMO\rBRUN DEMO\rTYPE MISSING\r")
        wait_until = frame + 240
      elseif stage == 3 and #keys_queue == 0 and frame >= wait_until then
        check(screen_has("T README") ~= nil, "CATALOG text entry")
        check(screen_has("B DEMO") ~= nil, "CATALOG binary entry")
        check(screen_has("SPAGHETTI COMPUTER") ~= nil, "TYPE README")
        check(screen_has("LOADED") ~= nil, "BLOAD DEMO")
        check(emu.read(0x6000, CPU) == 0xA9, "binary copied to PRG-RAM")
        check(screen_has("OK") ~= nil, "BRUN DEMO returns")
        check(screen_has("FILE NOT FOUND") ~= nil, "missing file error")
        check_ppu_integrity("after disk commands")
        stage = 4
        enqueue("SAVE COPY 6000 000B\rRENAME COPY NEW\rCATALOG\rDELETE NEW\rBLOAD NEW\rDELETE DEMO\r")
        wait_until = frame + 260
      elseif stage == 4 and #keys_queue == 0 and frame >= wait_until then
        check(screen_has("B NEW") ~= nil, "renamed RAM file listed")
        check(screen_has("FILE NOT FOUND") ~= nil, "deleted file not found")
        check(screen_has("READ ONLY") ~= nil, "ROM delete rejected")
        check_ppu_integrity("after RAM disk commands")
        if failures == 0 then
          print("ALL PASS")
          emu.stop(0)
        else
          print("FAILURES: " .. failures)
          emu.stop(1)
        end
      end

      if frame > 1900 then
        print("TIMEOUT stage=" .. stage .. " failures=" .. failures)
        for r = 0, 10 do print(string.format("R%02d:%s", r, row(r))) end
        emu.stop(1)
      end
    end)
    if not ok2 then
      print("CALLBACK ERROR: " .. tostring(err2))
      emu.stop(2)
    end
  end, emu.eventType.endFrame)
end)

if not ok then
  print("SETUP ERROR: " .. tostring(top_err))
  emu.stop(2)
end
