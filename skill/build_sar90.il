;; =====================================================================
;; build_sar90.il  -  SAR90 auto-builder for Cadence Virtuoso IC6.1.7, gpdk090 (all transistor level)
;; 6-bit 1 MS/s SAR ADC  (Spice It Up 2026, Project B)
;;
;; Creates, in your library (e.g. SAR90), every schematic with all wiring, plus a symbol for each
;; sub-cell, plus 6 ready testbenches. Nets are joined by short wire stubs with
;; net-name labels (electrically identical to drawn wires; schCheck verifies).
;;
;; BEFORE LOADING (see the guide, Part B):
;;   1. Library SAR90 exists and is attached to gpdk090
;;   2. Nothing else: this version is 100 % transistor level (no Verilog-A)
;;
;; USE (in the CIW):
;;   load("~/sar90_kit/skill/build_sar90.il")
;;   sarBuildAll("SAR90" "gpdk090" "100n")
;; Optional low-Vt switches/devices: set sarNmos / sarPmos before calling, e.g.
;;   sarNmos = "nmos1v_lvt"  sarPmos = "pmos1v_lvt"
;; Re-running overwrites the generated schematics and symbols.
;; =====================================================================

unless(boundp('sarNmos) && sarNmos sarNmos = "nmos1v")
unless(boundp('sarPmos) && sarPmos sarPmos = "pmos1v")
sarLib = "SAR90"  sarPdk = "gpdk090"  sarL = "100n"  sarL2 = "200n"
sarX = 0.0  sarY = 0.0  sarRowH = 0.0
sarMaxW = 16.0  sarGap = 1.75  sarStubLen = 0.25  sarErrors = 0

;; ---------- open a symbol master
procedure( sarMaster(lib cell)
  let( (m)
    m = dbOpenCellViewByType(lib cell "symbol" nil "r")
    unless(m
      printf("*** SAR6: symbol %s/%s/symbol NOT FOUND - create it first\n" lib cell)
      sarErrors = plus(sarErrors 1))
    m))

;; ---------- set one CDF parameter and run its callback (like typing it in the Properties form)
procedure( sarSetParam(inst name val)
  let( (cdfgData cdfgForm p ok)
    cdfgData = cdfGetInstCDF(inst)
    p = when(cdfgData cdfFindParamByName(cdfgData name))
    if(p then
      ok = if(p~>paramType == "string" || p~>paramType == "cyclic"
              then errset(p~>value = val)
              else errset(p~>value = evalstring(val)))
      unless(ok errset(p~>value = val))
      when(stringp(p~>callback) && p~>callback != ""
        errset(evalstring(p~>callback)))
    else
      dbReplaceProp(inst name "string" val))
    t))

;; ---------- place an instance in a left-to-right, top-to-bottom grid
procedure( sarPlace(cv name master)
  let( (inst bb w h)
    inst = schCreateInst(cv master name 0:0 "R0")
    bb = inst~>bBox
    w = difference(xCoord(upperRight(bb)) xCoord(lowerLeft(bb)))
    h = difference(yCoord(upperRight(bb)) yCoord(lowerLeft(bb)))
    dbDeleteObject(inst)
    when(sarX > 0.0 && sarX + w > sarMaxW
      sarX = 0.0  sarY = difference(sarY plus(sarRowH sarGap))  sarRowH = 0.0)
    inst = schCreateInst(cv master name
              list(difference(sarX xCoord(lowerLeft(bb))) difference(sarY yCoord(upperRight(bb)))) "R0")
    sarX = plus(sarX w sarGap)
    sarRowH = max(sarRowH h)
    inst))

;; ---------- wire stub from an instance terminal, labelled with the net name
procedure( sarStub(cv inst term net)
  let( (tm pin bb pt ibb dl dr db dt m end w x y)
    tm = if(term then car(setof(trm inst~>master~>terminals equal(trm~>name term)))
                 else car(inst~>master~>terminals))
    if(!tm || !tm~>pins then
      printf("*** SAR6: terminal %L not found on %s/%s\n" term inst~>name inst~>cellName)
      sarErrors = plus(sarErrors 1)
    else
      pin = car(tm~>pins)
      bb  = dbTransformBBox(pin~>fig~>bBox inst~>transform)
      pt  = centerBox(bb)
      x = xCoord(pt)  y = yCoord(pt)
      ibb = inst~>bBox
      dl = difference(x xCoord(lowerLeft(ibb)))   dr = difference(xCoord(upperRight(ibb)) x)
      db = difference(y yCoord(lowerLeft(ibb)))   dt = difference(yCoord(upperRight(ibb)) y)
      m = min(dl dr db dt)
      end = cond( (equal(m dl) list(difference(x sarStubLen) y))
                  (equal(m dr) list(plus(x sarStubLen) y))
                  (equal(m db) list(x difference(y sarStubLen)))
                  (t           list(x plus(y sarStubLen))))
      w = car(schCreateWire(cv "draw" "full" list(pt end) 0.0625 0.0625 0.0))
      when(w schCreateWireLabel(cv w end net "lowerLeft" "R0" "stick" 0.0625 nil)))
    t))

;; ---------- one instance: place, set params, wire every terminal
procedure( sarInst(cv name lib cell params conns)
  let( (master inst)
    master = sarMaster(lib cell)
    when(master
      inst = sarPlace(cv name master)
      foreach(pv params sarSetParam(inst car(pv) cadr(pv)))
      foreach(tn conns sarStub(cv inst car(tn) cadr(tn)))
      inst)))

;; ---------- schematic pins in a column on the left
procedure( sarPins(cv pins)
  let( (mi mo mio m y p)
    mi  = dbOpenCellViewByType("basic" "ipin"  "symbol" nil "r")
    mo  = dbOpenCellViewByType("basic" "opin"  "symbol" nil "r")
    mio = dbOpenCellViewByType("basic" "iopin" "symbol" nil "r")
    y = 0.0
    foreach(pd pins
      m = cond( (equal(cadr(pd) "input") mi) (equal(cadr(pd) "output") mo) (t mio))
      p = schCreatePin(cv m car(pd) cadr(pd) nil list(-4.0 y) "R0")
      when(p errset(sarStub(cv p nil car(pd))))
      y = difference(y 0.5))
    t))

procedure( sarNewCV(cell)
  sarX = 0.0  sarY = 0.0  sarRowH = 0.0
  dbOpenCellViewByType(sarLib cell "schematic" "schematic" "w"))

procedure( sarFinish(cv makeSym)
  let( (cell r)
    cell = cv~>cellName
    r = schCheck(cv)
    dbSave(cv)
    printf("SAR6: %-12s saved   schCheck (errors warnings) = %L\n" cell r)
    when(car(r) && car(r) > 0 sarErrors = plus(sarErrors 1))
    dbClose(cv)
    when(makeSym
      unless(errset(schViewToView(sarLib cell "schematic" sarLib cell "symbol"
                                  "schSchemToPinList" "schPinListToSymbol"))
        printf("*** SAR6: auto symbol failed for %s - use Create > Cellview > From Cellview\n" cell)
        sarErrors = plus(sarErrors 1)))
    t))


;; ---- inv: Inverter: Y = NOT A
procedure( sarBuild_inv()
  let( (cv)
    cv = sarNewCV("inv")
    sarPins(cv list(list("A" "input") list("Y" "output") list("VDD" "inputOutput") list("VSS" "inputOutput")))
    sarInst(cv "MP" sarPdk sarPmos
      list(list("w" "1u") list("l" sarL) list("fw" "1u") list("fingers" "1"))
      list(list("D" "Y") list("G" "A") list("S" "VDD") list("B" "VDD")))
    sarInst(cv "MN" sarPdk sarNmos
      list(list("w" "500n") list("l" sarL) list("fw" "500n") list("fingers" "1"))
      list(list("D" "Y") list("G" "A") list("S" "VSS") list("B" "VSS")))
    sarFinish(cv t)))

;; ---- nand2: NAND: Y = NOT(A AND B)
procedure( sarBuild_nand2()
  let( (cv)
    cv = sarNewCV("nand2")
    sarPins(cv list(list("A" "input") list("B" "input") list("Y" "output") list("VDD" "inputOutput") list("VSS" "inputOutput")))
    sarInst(cv "MP1" sarPdk sarPmos
      list(list("w" "1u") list("l" sarL) list("fw" "1u") list("fingers" "1"))
      list(list("D" "Y") list("G" "A") list("S" "VDD") list("B" "VDD")))
    sarInst(cv "MP2" sarPdk sarPmos
      list(list("w" "1u") list("l" sarL) list("fw" "1u") list("fingers" "1"))
      list(list("D" "Y") list("G" "B") list("S" "VDD") list("B" "VDD")))
    sarInst(cv "MN1" sarPdk sarNmos
      list(list("w" "1u") list("l" sarL) list("fw" "1u") list("fingers" "1"))
      list(list("D" "Y") list("G" "A") list("S" "X") list("B" "VSS")))
    sarInst(cv "MN2" sarPdk sarNmos
      list(list("w" "1u") list("l" sarL) list("fw" "1u") list("fingers" "1"))
      list(list("D" "X") list("G" "B") list("S" "VSS") list("B" "VSS")))
    sarFinish(cv t)))

;; ---- nor2: NOR: Y = NOT(A OR B)
procedure( sarBuild_nor2()
  let( (cv)
    cv = sarNewCV("nor2")
    sarPins(cv list(list("A" "input") list("B" "input") list("Y" "output") list("VDD" "inputOutput") list("VSS" "inputOutput")))
    sarInst(cv "MP1" sarPdk sarPmos
      list(list("w" "2u") list("l" sarL) list("fw" "2u") list("fingers" "1"))
      list(list("D" "X") list("G" "A") list("S" "VDD") list("B" "VDD")))
    sarInst(cv "MP2" sarPdk sarPmos
      list(list("w" "2u") list("l" sarL) list("fw" "2u") list("fingers" "1"))
      list(list("D" "Y") list("G" "B") list("S" "X") list("B" "VDD")))
    sarInst(cv "MN1" sarPdk sarNmos
      list(list("w" "500n") list("l" sarL) list("fw" "500n") list("fingers" "1"))
      list(list("D" "Y") list("G" "A") list("S" "VSS") list("B" "VSS")))
    sarInst(cv "MN2" sarPdk sarNmos
      list(list("w" "500n") list("l" sarL) list("fw" "500n") list("fingers" "1"))
      list(list("D" "Y") list("G" "B") list("S" "VSS") list("B" "VSS")))
    sarFinish(cv t)))

;; ---- tg: Small transmission gate (switch): A-B connected when EN = 1 (ENB = 0)
procedure( sarBuild_tg()
  let( (cv)
    cv = sarNewCV("tg")
    sarPins(cv list(list("A" "inputOutput") list("B" "inputOutput") list("EN" "input") list("ENB" "input") list("VDD" "inputOutput") list("VSS" "inputOutput")))
    sarInst(cv "MN" sarPdk sarNmos
      list(list("w" "500n") list("l" sarL) list("fw" "500n") list("fingers" "1"))
      list(list("D" "A") list("G" "EN") list("S" "B") list("B" "VSS")))
    sarInst(cv "MP" sarPdk sarPmos
      list(list("w" "1u") list("l" sarL) list("fw" "1u") list("fingers" "1"))
      list(list("D" "A") list("G" "ENB") list("S" "B") list("B" "VDD")))
    sarFinish(cv t)))

;; ---- sar_bit: One SAR bit: latch + output gate. B = 1 while T = 1; when T falls the latch keeps the comparator decision D; RSTB = 0 clears it
procedure( sarBuild_sar_bit()
  let( (cv)
    cv = sarNewCV("sar_bit")
    sarPins(cv list(list("T" "input") list("D" "input") list("RSTB" "input") list("B" "output") list("VDD" "inputOutput") list("VSS" "inputOutput")))
    sarInst(cv "XI1" sarLib "inv"
      list()
      list(list("A" "T") list("Y" "TB") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XT1" sarLib "tg"
      list()
      list(list("A" "D") list("B" "X") list("EN" "T") list("ENB" "TB") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XN1" sarLib "nand2"
      list()
      list(list("A" "X") list("B" "RSTB") list("Y" "XB") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XI2" sarLib "inv"
      list()
      list(list("A" "XB") list("Y" "H") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XT2" sarLib "tg"
      list()
      list(list("A" "H") list("B" "X") list("EN" "TB") list("ENB" "T") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XN2" sarLib "nand2"
      list()
      list(list("A" "TB") list("B" "XB") list("Y" "B") list("VDD" "VDD") list("VSS" "VSS")))
    sarFinish(cv t)))

;; ---- sar_logic: SAR register = 6 x sar_bit
procedure( sarBuild_sar_logic()
  let( (cv)
    cv = sarNewCV("sar_logic")
    sarPins(cv list(list("T5" "input") list("T4" "input") list("T3" "input") list("T2" "input") list("T1" "input") list("T0" "input") list("CMP" "input") list("RSTB" "input") list("B5" "output") list("B4" "output") list("B3" "output") list("B2" "output") list("B1" "output") list("B0" "output") list("VDD" "inputOutput") list("VSS" "inputOutput")))
    sarInst(cv "XB5" sarLib "sar_bit"
      list()
      list(list("T" "T5") list("D" "CMP") list("RSTB" "RSTB") list("B" "B5") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XB4" sarLib "sar_bit"
      list()
      list(list("T" "T4") list("D" "CMP") list("RSTB" "RSTB") list("B" "B4") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XB3" sarLib "sar_bit"
      list()
      list(list("T" "T3") list("D" "CMP") list("RSTB" "RSTB") list("B" "B3") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XB2" sarLib "sar_bit"
      list()
      list(list("T" "T2") list("D" "CMP") list("RSTB" "RSTB") list("B" "B2") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XB1" sarLib "sar_bit"
      list()
      list(list("T" "T1") list("D" "CMP") list("RSTB" "RSTB") list("B" "B1") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XB0" sarLib "sar_bit"
      list()
      list(list("T" "T0") list("D" "CMP") list("RSTB" "RSTB") list("B" "B0") list("VDD" "VDD") list("VSS" "VSS")))
    sarFinish(cv t)))

;; ---- bps: Bottom-plate switch: BOT = BUS (sampling) / VREF (B=1) / GND (B=0)
procedure( sarBuild_bps()
  let( (cv)
    cv = sarNewCV("bps")
    sarPins(cv list(list("BOT" "inputOutput") list("BUS" "inputOutput") list("VREF" "inputOutput") list("PHIS" "input") list("PHISB" "input") list("B" "input") list("VDD" "inputOutput") list("VSS" "inputOutput")))
    sarInst(cv "MBN" sarPdk sarNmos
      list(list("w" "2u") list("l" sarL) list("fw" "2u") list("fingers" "1"))
      list(list("D" "BUS") list("G" "PHIS") list("S" "BOT") list("B" "VSS")))
    sarInst(cv "MBP" sarPdk sarPmos
      list(list("w" "4u") list("l" sarL) list("fw" "4u") list("fingers" "1"))
      list(list("D" "BUS") list("G" "PHISB") list("S" "BOT") list("B" "VDD")))
    sarInst(cv "XNA" sarLib "nand2"
      list()
      list(list("A" "B") list("B" "PHISB") list("Y" "REFB") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "MR" sarPdk sarPmos
      list(list("w" "4u") list("l" sarL) list("fw" "4u") list("fingers" "1"))
      list(list("D" "VREF") list("G" "REFB") list("S" "BOT") list("B" "VDD")))
    sarInst(cv "XNO" sarLib "nor2"
      list()
      list(list("A" "B") list("B" "PHIS") list("Y" "GEN") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "MG" sarPdk sarNmos
      list(list("w" "2u") list("l" sarL) list("fw" "2u") list("fingers" "1"))
      list(list("D" "BOT") list("G" "GEN") list("S" "VSS") list("B" "VSS")))
    sarFinish(cv t)))

;; ---- cdac: Capacitor DAC: 32-16-8-4-2-1-1 x 20 fF (1.28 pF) + 7 bottom-plate switches
procedure( sarBuild_cdac()
  let( (cv)
    cv = sarNewCV("cdac")
    sarPins(cv list(list("BUS" "inputOutput") list("TOP" "inputOutput") list("VREF" "inputOutput") list("PHIS" "input") list("PHISB" "input") list("B5" "input") list("B4" "input") list("B3" "input") list("B2" "input") list("B1" "input") list("B0" "input") list("VDD" "inputOutput") list("VSS" "inputOutput")))
    sarInst(cv "C5" "analogLib" "cap"
      list(list("c" "640f"))
      list(list("PLUS" "TOP") list("MINUS" "BOT5")))
    sarInst(cv "C4" "analogLib" "cap"
      list(list("c" "320f"))
      list(list("PLUS" "TOP") list("MINUS" "BOT4")))
    sarInst(cv "C3" "analogLib" "cap"
      list(list("c" "160f"))
      list(list("PLUS" "TOP") list("MINUS" "BOT3")))
    sarInst(cv "C2" "analogLib" "cap"
      list(list("c" "80f"))
      list(list("PLUS" "TOP") list("MINUS" "BOT2")))
    sarInst(cv "C1" "analogLib" "cap"
      list(list("c" "40f"))
      list(list("PLUS" "TOP") list("MINUS" "BOT1")))
    sarInst(cv "C0" "analogLib" "cap"
      list(list("c" "20f"))
      list(list("PLUS" "TOP") list("MINUS" "BOT0")))
    sarInst(cv "CD" "analogLib" "cap"
      list(list("c" "20f"))
      list(list("PLUS" "TOP") list("MINUS" "BOTD")))
    sarInst(cv "SW5" sarLib "bps"
      list()
      list(list("BOT" "BOT5") list("BUS" "BUS") list("VREF" "VREF") list("PHIS" "PHIS") list("PHISB" "PHISB") list("B" "B5") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "SW4" sarLib "bps"
      list()
      list(list("BOT" "BOT4") list("BUS" "BUS") list("VREF" "VREF") list("PHIS" "PHIS") list("PHISB" "PHISB") list("B" "B4") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "SW3" sarLib "bps"
      list()
      list(list("BOT" "BOT3") list("BUS" "BUS") list("VREF" "VREF") list("PHIS" "PHIS") list("PHISB" "PHISB") list("B" "B3") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "SW2" sarLib "bps"
      list()
      list(list("BOT" "BOT2") list("BUS" "BUS") list("VREF" "VREF") list("PHIS" "PHIS") list("PHISB" "PHISB") list("B" "B2") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "SW1" sarLib "bps"
      list()
      list(list("BOT" "BOT1") list("BUS" "BUS") list("VREF" "VREF") list("PHIS" "PHIS") list("PHISB" "PHISB") list("B" "B1") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "SW0" sarLib "bps"
      list()
      list(list("BOT" "BOT0") list("BUS" "BUS") list("VREF" "VREF") list("PHIS" "PHIS") list("PHISB" "PHISB") list("B" "B0") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "SWD" sarLib "bps"
      list()
      list(list("BOT" "BOTD") list("BUS" "BUS") list("VREF" "VREF") list("PHIS" "PHIS") list("PHISB" "PHISB") list("B" "VSS") list("VDD" "VDD") list("VSS" "VSS")))
    sarFinish(cv t)))

;; ---- tg_in: Input sampling switch (big transmission gate): VIN -> BUS while PHIS = 1
procedure( sarBuild_tg_in()
  let( (cv)
    cv = sarNewCV("tg_in")
    sarPins(cv list(list("A" "inputOutput") list("B" "inputOutput") list("EN" "input") list("ENB" "input") list("VDD" "inputOutput") list("VSS" "inputOutput")))
    sarInst(cv "MN" sarPdk sarNmos
      list(list("w" "4u") list("l" sarL) list("fw" "4u") list("fingers" "1"))
      list(list("D" "A") list("G" "EN") list("S" "B") list("B" "VSS")))
    sarInst(cv "MP" sarPdk sarPmos
      list(list("w" "8u") list("l" sarL) list("fw" "8u") list("fingers" "1"))
      list(list("D" "A") list("G" "ENB") list("S" "B") list("B" "VDD")))
    sarFinish(cv t)))

;; ---- s0_switch: Top-plate switch S0: TOP -> VCM while PHIS0 = 1
procedure( sarBuild_s0_switch()
  let( (cv)
    cv = sarNewCV("s0_switch")
    sarPins(cv list(list("A" "inputOutput") list("B" "inputOutput") list("EN" "input") list("VSS" "inputOutput")))
    sarInst(cv "MN" sarPdk sarNmos
      list(list("w" "2u") list("l" sarL) list("fw" "2u") list("fingers" "1"))
      list(list("D" "A") list("G" "EN") list("S" "B") list("B" "VSS")))
    sarFinish(cv t)))

;; ---- strongarm: StrongARM latch: OUTM goes low when INP > INN
procedure( sarBuild_strongarm()
  let( (cv)
    cv = sarNewCV("strongarm")
    sarPins(cv list(list("INP" "input") list("INN" "input") list("CLK" "input") list("OUTP" "output") list("OUTM" "output") list("VDD" "inputOutput") list("VSS" "inputOutput")))
    sarInst(cv "M0" sarPdk sarNmos
      list(list("w" "4u") list("l" sarL) list("fw" "4u") list("fingers" "1"))
      list(list("D" "TAIL") list("G" "CLK") list("S" "VSS") list("B" "VSS")))
    sarInst(cv "M1" sarPdk sarNmos
      list(list("w" "4u") list("l" sarL2) list("fw" "4u") list("fingers" "1"))
      list(list("D" "P") list("G" "INP") list("S" "TAIL") list("B" "VSS")))
    sarInst(cv "M2" sarPdk sarNmos
      list(list("w" "4u") list("l" sarL2) list("fw" "4u") list("fingers" "1"))
      list(list("D" "Q") list("G" "INN") list("S" "TAIL") list("B" "VSS")))
    sarInst(cv "M3" sarPdk sarNmos
      list(list("w" "2u") list("l" sarL) list("fw" "2u") list("fingers" "1"))
      list(list("D" "OUTM") list("G" "OUTP") list("S" "P") list("B" "VSS")))
    sarInst(cv "M4" sarPdk sarNmos
      list(list("w" "2u") list("l" sarL) list("fw" "2u") list("fingers" "1"))
      list(list("D" "OUTP") list("G" "OUTM") list("S" "Q") list("B" "VSS")))
    sarInst(cv "M5" sarPdk sarPmos
      list(list("w" "2u") list("l" sarL) list("fw" "2u") list("fingers" "1"))
      list(list("D" "OUTM") list("G" "OUTP") list("S" "VDD") list("B" "VDD")))
    sarInst(cv "M6" sarPdk sarPmos
      list(list("w" "2u") list("l" sarL) list("fw" "2u") list("fingers" "1"))
      list(list("D" "OUTP") list("G" "OUTM") list("S" "VDD") list("B" "VDD")))
    sarInst(cv "S1" sarPdk sarPmos
      list(list("w" "1u") list("l" sarL) list("fw" "1u") list("fingers" "1"))
      list(list("D" "OUTM") list("G" "CLK") list("S" "VDD") list("B" "VDD")))
    sarInst(cv "S2" sarPdk sarPmos
      list(list("w" "1u") list("l" sarL) list("fw" "1u") list("fingers" "1"))
      list(list("D" "P") list("G" "CLK") list("S" "VDD") list("B" "VDD")))
    sarInst(cv "S3" sarPdk sarPmos
      list(list("w" "1u") list("l" sarL) list("fw" "1u") list("fingers" "1"))
      list(list("D" "OUTP") list("G" "CLK") list("S" "VDD") list("B" "VDD")))
    sarInst(cv "S4" sarPdk sarPmos
      list(list("w" "1u") list("l" sarL) list("fw" "1u") list("fingers" "1"))
      list(list("D" "Q") list("G" "CLK") list("S" "VDD") list("B" "VDD")))
    sarFinish(cv t)))

;; ---- sr_latch: SR latch from 2 NOR: S=1 -> Q=1, R=1 -> Q=0, both 0 -> hold
procedure( sarBuild_sr_latch()
  let( (cv)
    cv = sarNewCV("sr_latch")
    sarPins(cv list(list("S" "input") list("R" "input") list("Q" "output") list("QB" "output") list("VDD" "inputOutput") list("VSS" "inputOutput")))
    sarInst(cv "X1" sarLib "nor2"
      list()
      list(list("A" "R") list("B" "QB") list("Y" "Q") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "X2" sarLib "nor2"
      list()
      list(list("A" "S") list("B" "Q") list("Y" "QB") list("VDD" "VDD") list("VSS" "VSS")))
    sarFinish(cv t)))

;; ---- comparator: Comparator = StrongARM + 2 buffer inverters + NOR SR latch. Q = 1 when INP > INN
procedure( sarBuild_comparator()
  let( (cv)
    cv = sarNewCV("comparator")
    sarPins(cv list(list("INP" "input") list("INN" "input") list("CLK" "input") list("Q" "output") list("QB" "output") list("VDD" "inputOutput") list("VSS" "inputOutput")))
    sarInst(cv "XSA" sarLib "strongarm"
      list()
      list(list("INP" "INP") list("INN" "INN") list("CLK" "CLK") list("OUTP" "OUTP") list("OUTM" "OUTM") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XIM" sarLib "inv"
      list()
      list(list("A" "OUTM") list("Y" "S") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XIP" sarLib "inv"
      list()
      list(list("A" "OUTP") list("Y" "R") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XL" sarLib "sr_latch"
      list()
      list(list("S" "S") list("R" "R") list("Q" "Q") list("QB" "QB") list("VDD" "VDD") list("VSS" "VSS")))
    sarFinish(cv t)))

;; ---- sar_adc: Complete 6-bit SAR ADC
procedure( sarBuild_sar_adc()
  let( (cv)
    cv = sarNewCV("sar_adc")
    sarPins(cv list(list("VIN" "input") list("VREF" "inputOutput") list("VCM" "inputOutput") list("CLKC" "input") list("PHIS" "input") list("PHISB" "input") list("PHIS0" "input") list("T5" "input") list("T4" "input") list("T3" "input") list("T2" "input") list("T1" "input") list("T0" "input") list("VDD" "inputOutput") list("VDDC" "inputOutput") list("VSS" "inputOutput") list("B5" "output") list("B4" "output") list("B3" "output") list("B2" "output") list("B1" "output") list("B0" "output")))
    sarInst(cv "XTG" sarLib "tg_in"
      list()
      list(list("A" "VIN") list("B" "BUS") list("EN" "PHIS") list("ENB" "PHISB") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XS0" sarLib "s0_switch"
      list()
      list(list("A" "TOP") list("B" "VCM") list("EN" "PHIS0") list("VSS" "VSS")))
    sarInst(cv "XDAC" sarLib "cdac"
      list()
      list(list("BUS" "BUS") list("TOP" "TOP") list("VREF" "VREF") list("PHIS" "PHIS") list("PHISB" "PHISB") list("B0" "B0") list("B1" "B1") list("B2" "B2") list("B3" "B3") list("B4" "B4") list("B5" "B5") list("VDD" "VDD") list("VSS" "VSS")))
    sarInst(cv "XCMP" sarLib "comparator"
      list()
      list(list("INP" "VCM") list("INN" "TOP") list("CLK" "CLKC") list("Q" "CMP") list("QB" "CMPB") list("VDD" "VDDC") list("VSS" "VSS")))
    sarInst(cv "XSAR" sarLib "sar_logic"
      list()
      list(list("T0" "T0") list("T1" "T1") list("T2" "T2") list("T3" "T3") list("T4" "T4") list("T5" "T5") list("CMP" "CMP") list("RSTB" "PHISB") list("B0" "B0") list("B1" "B1") list("B2" "B2") list("B3" "B3") list("B4" "B4") list("B5" "B5") list("VDD" "VDD") list("VSS" "VSS")))
    sarFinish(cv t)))

;; ---- tb_ron: Task 3: Ron of input switch and S0 (DC sweep Vin)
procedure( sarBuild_tb_ron()
  let( (cv)
    cv = sarNewCV("tb_ron")
    sarInst(cv "GND0" "analogLib" "gnd"
      list()
      list(list("gnd!" "gnd!")))
    sarInst(cv "VDD0" "analogLib" "vdc"
      list(list("vdc" "1"))
      list(list("PLUS" "VDD") list("MINUS" "gnd!")))
    sarInst(cv "VA" "analogLib" "vdc"
      list(list("vdc" "Vin"))
      list(list("PLUS" "NA") list("MINUS" "gnd!")))
    sarInst(cv "VB" "analogLib" "vdc"
      list(list("vdc" "Vin-1m"))
      list(list("PLUS" "NB") list("MINUS" "gnd!")))
    sarInst(cv "XTG" sarLib "tg_in"
      list()
      list(list("A" "NA") list("B" "NB") list("EN" "VDD") list("ENB" "gnd!") list("VDD" "VDD") list("VSS" "gnd!")))
    sarInst(cv "VA2" "analogLib" "vdc"
      list(list("vdc" "Vin"))
      list(list("PLUS" "NA2") list("MINUS" "gnd!")))
    sarInst(cv "VB2" "analogLib" "vdc"
      list(list("vdc" "Vin-1m"))
      list(list("PLUS" "NB2") list("MINUS" "gnd!")))
    sarInst(cv "XS0" sarLib "s0_switch"
      list()
      list(list("A" "NA2") list("B" "NB2") list("EN" "VDD") list("VSS" "gnd!")))
    sarFinish(cv nil)))

;; ---- tb_comp: Task 4: comparator
procedure( sarBuild_tb_comp()
  let( (cv)
    cv = sarNewCV("tb_comp")
    sarInst(cv "GND0" "analogLib" "gnd"
      list()
      list(list("gnd!" "gnd!")))
    sarInst(cv "VDDC" "analogLib" "vdc"
      list(list("vdc" "1"))
      list(list("PLUS" "VDDC") list("MINUS" "gnd!")))
    sarInst(cv "VP" "analogLib" "vdc"
      list(list("vdc" "Vcmi+dV/2"))
      list(list("PLUS" "INP") list("MINUS" "gnd!")))
    sarInst(cv "VN" "analogLib" "vdc"
      list(list("vdc" "Vcmi-dV/2"))
      list(list("PLUS" "INN") list("MINUS" "gnd!")))
    sarInst(cv "VCLKC" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "63.5n") list("pw" "55n") list("per" "125n") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "CLKC") list("MINUS" "gnd!")))
    sarInst(cv "XC" sarLib "comparator"
      list()
      list(list("INP" "INP") list("INN" "INN") list("CLK" "CLKC") list("Q" "Q") list("QB" "QB") list("VDD" "VDDC") list("VSS" "gnd!")))
    sarFinish(cv nil)))

;; ---- tb_sarlogic: Task 5: SAR logic with stand-in comparator -> 101010 = 42
procedure( sarBuild_tb_sarlogic()
  let( (cv)
    cv = sarNewCV("tb_sarlogic")
    sarInst(cv "GND0" "analogLib" "gnd"
      list()
      list(list("gnd!" "gnd!")))
    sarInst(cv "VDD0" "analogLib" "vdc"
      list(list("vdc" "1"))
      list(list("PLUS" "VDD") list("MINUS" "gnd!")))
    sarInst(cv "VPHISB" "analogLib" "vpulse"
      list(list("v1" "1") list("v2" "0") list("td" "0") list("pw" "127n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "PHISB") list("MINUS" "gnd!")))
    sarInst(cv "VT5" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "0") list("pw" "254n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T5") list("MINUS" "gnd!")))
    sarInst(cv "VT4" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "254n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T4") list("MINUS" "gnd!")))
    sarInst(cv "VT3" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "379n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T3") list("MINUS" "gnd!")))
    sarInst(cv "VT2" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "504n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T2") list("MINUS" "gnd!")))
    sarInst(cv "VT1" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "629n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T1") list("MINUS" "gnd!")))
    sarInst(cv "VT0" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "754n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T0") list("MINUS" "gnd!")))
    sarInst(cv "VCMP" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "192n") list("pw" "125n") list("per" "250n") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "CMP") list("MINUS" "gnd!")))
    sarInst(cv "XSAR" sarLib "sar_logic"
      list()
      list(list("T0" "T0") list("T1" "T1") list("T2" "T2") list("T3" "T3") list("T4" "T4") list("T5" "T5") list("CMP" "CMP") list("RSTB" "PHISB") list("VDD" "VDD") list("VSS" "gnd!") list("B0" "B0") list("B1" "B1") list("B2" "B2") list("B3" "B3") list("B4" "B4") list("B5" "B5")))
    sarFinish(cv nil)))

;; ---- tb_cdac: Task 2: C-DAC alone, bits = code
procedure( sarBuild_tb_cdac()
  let( (cv)
    cv = sarNewCV("tb_cdac")
    sarInst(cv "GND0" "analogLib" "gnd"
      list()
      list(list("gnd!" "gnd!")))
    sarInst(cv "VDD0" "analogLib" "vdc"
      list(list("vdc" "1"))
      list(list("PLUS" "VDD") list("MINUS" "gnd!")))
    sarInst(cv "VREF" "analogLib" "vdc"
      list(list("vdc" "1"))
      list(list("PLUS" "VREF") list("MINUS" "gnd!")))
    sarInst(cv "VCM" "analogLib" "vdc"
      list(list("vdc" "0.5"))
      list(list("PLUS" "VCM") list("MINUS" "gnd!")))
    sarInst(cv "VIN" "analogLib" "vdc"
      list(list("vdc" "0"))
      list(list("PLUS" "BUS") list("MINUS" "gnd!")))
    sarInst(cv "VPHIS" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "0") list("pw" "127n") list("per" "100u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "PHIS") list("MINUS" "gnd!")))
    sarInst(cv "VPHISB" "analogLib" "vpulse"
      list(list("v1" "1") list("v2" "0") list("td" "0") list("pw" "127n") list("per" "100u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "PHISB") list("MINUS" "gnd!")))
    sarInst(cv "VPHIS0" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "0") list("pw" "125n") list("per" "100u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "PHIS0") list("MINUS" "gnd!")))
    sarInst(cv "XS0" sarLib "s0_switch"
      list()
      list(list("A" "TOP") list("B" "VCM") list("EN" "PHIS0") list("VSS" "gnd!")))
    sarInst(cv "VB5" "analogLib" "vdc"
      list(list("vdc" "b5"))
      list(list("PLUS" "B5") list("MINUS" "gnd!")))
    sarInst(cv "VB4" "analogLib" "vdc"
      list(list("vdc" "b4"))
      list(list("PLUS" "B4") list("MINUS" "gnd!")))
    sarInst(cv "VB3" "analogLib" "vdc"
      list(list("vdc" "b3"))
      list(list("PLUS" "B3") list("MINUS" "gnd!")))
    sarInst(cv "VB2" "analogLib" "vdc"
      list(list("vdc" "b2"))
      list(list("PLUS" "B2") list("MINUS" "gnd!")))
    sarInst(cv "VB1" "analogLib" "vdc"
      list(list("vdc" "b1"))
      list(list("PLUS" "B1") list("MINUS" "gnd!")))
    sarInst(cv "VB0" "analogLib" "vdc"
      list(list("vdc" "b0"))
      list(list("PLUS" "B0") list("MINUS" "gnd!")))
    sarInst(cv "XDAC" sarLib "cdac"
      list()
      list(list("BUS" "BUS") list("TOP" "TOP") list("VREF" "VREF") list("PHIS" "PHIS") list("PHISB" "PHISB") list("VDD" "VDD") list("VSS" "gnd!") list("B0" "B0") list("B1" "B1") list("B2" "B2") list("B3" "B3") list("B4" "B4") list("B5" "B5")))
    sarFinish(cv nil)))

;; ---- tb_adc_dc: Tasks 3, 6, 7, 9: full ADC, DC input
procedure( sarBuild_tb_adc_dc()
  let( (cv)
    cv = sarNewCV("tb_adc_dc")
    sarInst(cv "GND0" "analogLib" "gnd"
      list()
      list(list("gnd!" "gnd!")))
    sarInst(cv "VIN" "analogLib" "vdc"
      list(list("vdc" "Vin"))
      list(list("PLUS" "VIN") list("MINUS" "gnd!")))
    sarInst(cv "VREF" "analogLib" "vdc"
      list(list("vdc" "1"))
      list(list("PLUS" "VREF") list("MINUS" "gnd!")))
    sarInst(cv "VCM" "analogLib" "vdc"
      list(list("vdc" "0.5"))
      list(list("PLUS" "VCM") list("MINUS" "gnd!")))
    sarInst(cv "VDD0" "analogLib" "vdc"
      list(list("vdc" "1"))
      list(list("PLUS" "VDD") list("MINUS" "gnd!")))
    sarInst(cv "VDDC" "analogLib" "vdc"
      list(list("vdc" "1"))
      list(list("PLUS" "VDDC") list("MINUS" "gnd!")))
    sarInst(cv "VPHIS" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "0") list("pw" "127n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "PHIS") list("MINUS" "gnd!")))
    sarInst(cv "VPHISB" "analogLib" "vpulse"
      list(list("v1" "1") list("v2" "0") list("td" "0") list("pw" "127n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "PHISB") list("MINUS" "gnd!")))
    sarInst(cv "VPHIS0" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "0") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "PHIS0") list("MINUS" "gnd!")))
    sarInst(cv "VCLKC" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "63.5n") list("pw" "55n") list("per" "125n") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "CLKC") list("MINUS" "gnd!")))
    sarInst(cv "VT5" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "0") list("pw" "254n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T5") list("MINUS" "gnd!")))
    sarInst(cv "VT4" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "254n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T4") list("MINUS" "gnd!")))
    sarInst(cv "VT3" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "379n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T3") list("MINUS" "gnd!")))
    sarInst(cv "VT2" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "504n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T2") list("MINUS" "gnd!")))
    sarInst(cv "VT1" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "629n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T1") list("MINUS" "gnd!")))
    sarInst(cv "VT0" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "754n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T0") list("MINUS" "gnd!")))
    sarInst(cv "XADC" sarLib "sar_adc"
      list()
      list(list("VIN" "VIN") list("VREF" "VREF") list("VCM" "VCM") list("CLKC" "CLKC") list("PHIS" "PHIS") list("PHISB" "PHISB") list("PHIS0" "PHIS0") list("VDD" "VDD") list("VDDC" "VDDC") list("VSS" "gnd!") list("T0" "T0") list("T1" "T1") list("T2" "T2") list("T3" "T3") list("T4" "T4") list("T5" "T5") list("B0" "B0") list("B1" "B1") list("B2" "B2") list("B3" "B3") list("B4" "B4") list("B5" "B5")))
    sarFinish(cv nil)))

;; ---- tb_adc_sine: Task 8: sine input
procedure( sarBuild_tb_adc_sine()
  let( (cv)
    cv = sarNewCV("tb_adc_sine")
    sarInst(cv "GND0" "analogLib" "gnd"
      list()
      list(list("gnd!" "gnd!")))
    sarInst(cv "VIN" "analogLib" "vsin"
      list(list("sinedc" "0.5") list("ampl" "0.49") list("freq" "109.375k"))
      list(list("PLUS" "VIN") list("MINUS" "gnd!")))
    sarInst(cv "VREF" "analogLib" "vdc"
      list(list("vdc" "1"))
      list(list("PLUS" "VREF") list("MINUS" "gnd!")))
    sarInst(cv "VCM" "analogLib" "vdc"
      list(list("vdc" "0.5"))
      list(list("PLUS" "VCM") list("MINUS" "gnd!")))
    sarInst(cv "VDD0" "analogLib" "vdc"
      list(list("vdc" "1"))
      list(list("PLUS" "VDD") list("MINUS" "gnd!")))
    sarInst(cv "VDDC" "analogLib" "vdc"
      list(list("vdc" "1"))
      list(list("PLUS" "VDDC") list("MINUS" "gnd!")))
    sarInst(cv "VPHIS" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "0") list("pw" "127n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "PHIS") list("MINUS" "gnd!")))
    sarInst(cv "VPHISB" "analogLib" "vpulse"
      list(list("v1" "1") list("v2" "0") list("td" "0") list("pw" "127n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "PHISB") list("MINUS" "gnd!")))
    sarInst(cv "VPHIS0" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "0") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "PHIS0") list("MINUS" "gnd!")))
    sarInst(cv "VCLKC" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "63.5n") list("pw" "55n") list("per" "125n") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "CLKC") list("MINUS" "gnd!")))
    sarInst(cv "VT5" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "0") list("pw" "254n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T5") list("MINUS" "gnd!")))
    sarInst(cv "VT4" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "254n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T4") list("MINUS" "gnd!")))
    sarInst(cv "VT3" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "379n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T3") list("MINUS" "gnd!")))
    sarInst(cv "VT2" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "504n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T2") list("MINUS" "gnd!")))
    sarInst(cv "VT1" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "629n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T1") list("MINUS" "gnd!")))
    sarInst(cv "VT0" "analogLib" "vpulse"
      list(list("v1" "0") list("v2" "1") list("td" "754n") list("pw" "125n") list("per" "1u") list("tr" "100p") list("tf" "100p"))
      list(list("PLUS" "T0") list("MINUS" "gnd!")))
    sarInst(cv "XADC" sarLib "sar_adc"
      list()
      list(list("VIN" "VIN") list("VREF" "VREF") list("VCM" "VCM") list("CLKC" "CLKC") list("PHIS" "PHIS") list("PHISB" "PHISB") list("PHIS0" "PHIS0") list("VDD" "VDD") list("VDDC" "VDDC") list("VSS" "gnd!") list("T0" "T0") list("T1" "T1") list("T2" "T2") list("T3" "T3") list("T4" "T4") list("T5" "T5") list("B0" "B0") list("B1" "B1") list("B2" "B2") list("B3" "B3") list("B4" "B4") list("B5" "B5")))
    sarFinish(cv nil)))

;; ---------- build everything in dependency order
procedure( sarBuildAll(@optional (lib "SAR90") (pdk "gpdk090") (lmin "100n"))
  let( (ok)
    sarLib = lib  sarPdk = pdk  sarL = lmin
    sarL2 = sprintf(nil "%gn" 2.0 * evalstring(lmin) * 1e9)
    sarErrors = 0
    unless(ddGetObj(sarLib)
      error("SAR6: library %s does not exist - create it in Library Manager first" sarLib))
    unless(ddGetObj(sarPdk)
      error("SAR6: PDK library %s not found in cds.lib" sarPdk))
    printf("SAR6: building in %s, PDK %s, nmos %s, pmos %s, L = %s / %s\n"
           sarLib sarPdk sarNmos sarPmos sarL sarL2)
    sarBuild_inv()
    sarBuild_nand2()
    sarBuild_nor2()
    sarBuild_tg()
    sarBuild_sar_bit()
    sarBuild_sar_logic()
    sarBuild_bps()
    sarBuild_cdac()
    sarBuild_tg_in()
    sarBuild_s0_switch()
    sarBuild_strongarm()
    sarBuild_sr_latch()
    sarBuild_comparator()
    sarBuild_sar_adc()
    sarBuild_tb_ron()
    sarBuild_tb_comp()
    sarBuild_tb_sarlogic()
    sarBuild_tb_cdac()
    sarBuild_tb_adc_dc()
    sarBuild_tb_adc_sine()
    printf("\nSAR6: DONE - %d problem(s) reported%s\n" sarErrors
           if(sarErrors == 0 then ". Open SAR6/tb_logic first." else " - see messages above"))
    sarErrors == 0))

printf("SAR90 builder loaded. Run:  sarBuildAll(\"SAR90\" \"gpdk090\" \"100n\")\n")
