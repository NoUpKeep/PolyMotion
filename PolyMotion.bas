'==================================================================
' PolyMotion v0.2  -  a simple 3D keyframe animator for QB64 PE
'------------------------------------------------------------------
' Add shapes or load .obj models, keyframe their position,
' rotation and size on a timeline, play the animation back and
' export it as numbered PNG frames.
'
' Keep PolyMotion.ico next to this file - it's the program's icon.
' Needs QB64 Phoenix Edition 3.9 or newer (file dialogs,
' _INPUTBOX$, _COLORCHOOSERDIALOG, _SAVEIMAGE).
'==================================================================
OPTION _EXPLICIT
$EXEICON:'./PolyMotion.ico'

CONST SCRW = 1100, SCRH = 720
CONST VPX = 0, VPY = 32, VPW = 800, VPH = 540
CONST PANX = 806
CONST TLY = 576
CONST TRKX = 20, TRKW = 1060, TRKY = 614, TRKH = 38
CONST LISTY = 56, ROWH = 18
CONST NAMEY = 282, COLY = 306, PROPTOP = 338
CONST MAXOBJ = 24, MAXKEY = 300, LISTROWS = 12, MAXPARTKIND = 20
CONST MAXV = 150000, MAXF = 150000, MAXMESH = 200
CONST MAXT = 150000
CONST MAXBTN = 64
CONST NEARZ = 0.05
CONST PI = 3.141592653589793
CONST LX = 0.449, LY = 0.799, LZ = 0.399

'--- mesh store --------------------------------------------------
DIM SHARED MV(1 TO MAXV, 2) AS SINGLE
DIM SHARED MF(1 TO MAXF, 2) AS LONG
DIM SHARED meshVS(1 TO MAXMESH) AS LONG, meshVC(1 TO MAXMESH) AS LONG
DIM SHARED meshFS(1 TO MAXMESH) AS LONG, meshFC(1 TO MAXMESH) AS LONG
DIM SHARED numV AS LONG, numF AS LONG, numMesh AS LONG, meshFull AS LONG
DIM SHARED MFC(1 TO MAXF) AS _UNSIGNED LONG, curFaceCol AS _UNSIGNED LONG ' per-face colour (0 = object colour)
DIM SHARED cacheKind(1 TO MAXPARTKIND) AS STRING, cacheMesh(1 TO MAXPARTKIND) AS LONG, cacheCount AS LONG
DIM SHARED mtlName(1 TO 64) AS STRING, mtlCol(1 TO 64) AS _UNSIGNED LONG, mtlCount AS LONG

'--- objects and keyframes ---------------------------------------
' ov(o, 0..8) = pos x y z, rot x y z (degrees), size x y z
DIM SHARED objCount AS LONG, sel AS LONG
DIM SHARED objName(1 TO MAXOBJ) AS STRING, objSrc(1 TO MAXOBJ) AS STRING
DIM SHARED objMesh(1 TO MAXOBJ) AS LONG, objCol(1 TO MAXOBJ) AS _UNSIGNED LONG
DIM SHARED ov(1 TO MAXOBJ, 8) AS SINGLE
DIM SHARED keyCount(1 TO MAXOBJ) AS LONG
DIM SHARED keyFr(1 TO MAXOBJ, 1 TO MAXKEY) AS LONG
DIM SHARED keyV(1 TO MAXOBJ, 1 TO MAXKEY, 8) AS SINGLE

'--- timeline and options ----------------------------------------
DIM SHARED curFrame AS LONG, endFrame AS LONG, fpsRate AS LONG
DIM SHARED playing AS LONG, autoKey AS LONG, easeOn AS LONG, loopOn AS LONG
DIM SHARED lockScale AS LONG, cullOn AS LONG, gridOn AS LONG
DIM SHARED lastTick AS DOUBLE

'--- camera ------------------------------------------------------
DIM SHARED camYaw AS SINGLE, camPitch AS SINGLE, camDist AS SINGLE
DIM SHARED camTX AS SINGLE, camTY AS SINGLE, camTZ AS SINGLE
DIM SHARED eyeX AS SINGLE, eyeY AS SINGLE, eyeZ AS SINGLE
DIM SHARED fwX AS SINGLE, fwY AS SINGLE, fwZ AS SINGLE
DIM SHARED rgX AS SINGLE, rgY AS SINGLE, rgZ AS SINGLE
DIM SHARED upX AS SINGLE, upY AS SINGLE, upZ AS SINGLE
DIM SHARED focal AS SINGLE

'--- render buffers ----------------------------------------------
DIM SHARED wx(1 TO MAXV) AS SINGLE, wy(1 TO MAXV) AS SINGLE, wz(1 TO MAXV) AS SINGLE
DIM SHARED ez(1 TO MAXV) AS SINGLE, sx(1 TO MAXV) AS SINGLE, sy(1 TO MAXV) AS SINGLE
DIM SHARED triCount AS LONG
DIM SHARED tD(1 TO MAXT) AS SINGLE, tP(1 TO MAXT, 5) AS SINGLE
DIM SHARED tC(1 TO MAXT) AS _UNSIGNED LONG, tObj(1 TO MAXT) AS LONG, tOrd(1 TO MAXT) AS LONG

DIM SHARED vpImg AS LONG, bgImg AS LONG
DIM SHARED statusMsg AS STRING, statusTime AS DOUBLE
DIM SHARED dirty AS LONG, sceneFile AS STRING

'--- buttons -----------------------------------------------------
DIM SHARED btnCount AS LONG
DIM SHARED bX(1 TO MAXBTN) AS LONG, bY(1 TO MAXBTN) AS LONG
DIM SHARED bW(1 TO MAXBTN) AS LONG, bH(1 TO MAXBTN) AS LONG
DIM SHARED bLabel(1 TO MAXBTN) AS STRING, bId(1 TO MAXBTN) AS STRING

DIM SHARED palCol(1 TO 8) AS _UNSIGNED LONG
DIM SHARED bMode(1 TO MAXBTN) AS LONG, btnModeNow AS LONG
DIM SHARED listTop AS LONG

'--- Model Maker -------------------------------------------------
' While building a model, the scene's objects are put aside in the
' bk... arrays and the model's parts use the normal object arrays.
DIM SHARED modelMode AS LONG, editTarget AS LONG, modelName AS STRING, modelDirty AS LONG
DIM SHARED bkCount AS LONG, bkSel AS LONG, bkDirty AS LONG, bkFrame AS LONG
DIM SHARED bkName(1 TO MAXOBJ) AS STRING, bkSrc(1 TO MAXOBJ) AS STRING
DIM SHARED bkMesh(1 TO MAXOBJ) AS LONG, bkCol(1 TO MAXOBJ) AS _UNSIGNED LONG
DIM SHARED bkV(1 TO MAXOBJ, 8) AS SINGLE, bkKeyCount(1 TO MAXOBJ) AS LONG
DIM SHARED bkKeyFr(1 TO MAXOBJ, 1 TO MAXKEY) AS LONG, bkKeyV(1 TO MAXOBJ, 1 TO MAXKEY, 8) AS SINGLE
DIM SHARED bkCam(5) AS SINGLE

'--- mouse state -------------------------------------------------
DIM SHARED mx AS LONG, my AS LONG, pb1 AS LONG, pb2 AS LONG
DIM SHARED lastMX AS LONG, lastMY AS LONG
DIM SHARED pressT AS STRING, pressIdx AS LONG, pressX AS LONG, pressY AS LONG
DIM SHARED dragMoved AS LONG, rDrag AS LONG

'==================================================================
' Main program
'==================================================================
SCREEN _NEWIMAGE(SCRW, SCRH, 32)
$IF WIN THEN
    _ICON ' window icon = the program's icon (from $EXEICON)
$END IF
_TITLE "PolyMotion v0.2"
_PRINTMODE _KEEPBACKGROUND
vpImg = _NEWIMAGE(VPW, VPH, 32)
bgImg = _NEWIMAGE(VPW, VPH, 32)
MakeBackground
SetupPalette
SetupButtons
ResetScene

IF LCASE$(COMMAND$(1)) = "-selftest" THEN
    SelfTest COMMAND$(2), COMMAND$(3)
    SYSTEM
END IF

Status "Welcome! Add a shape from the toolbar to begin."
DO
    HandleKeys
    HandleMouse
    IF playing THEN AdvancePlayback
    DrawAll
    _DISPLAY
    IF _EXIT THEN
        IF ConfirmDiscard& THEN SYSTEM
    END IF
    _LIMIT 60
LOOP

'==================================================================
' Scene setup
'==================================================================
SUB ResetScene
    objCount = 0: sel = 0: listTop = 0
    numV = 0: numF = 0: numMesh = 0: meshFull = 0: cacheCount = 0: curFaceCol = 0
    modelMode = 0
    curFrame = 0: endFrame = 120: fpsRate = 24
    playing = 0: autoKey = -1: easeOn = -1: loopOn = -1
    lockScale = -1: cullOn = -1: gridOn = -1
    camYaw = 30: camPitch = 22: camDist = 12
    camTX = 0: camTY = 1: camTZ = 0
    dirty = 0: sceneFile = ""
    _TITLE "PolyMotion v0.2"
END SUB

SUB SetupPalette
    palCol(1) = _RGB32(230, 95, 85)
    palCol(2) = _RGB32(90, 160, 235)
    palCol(3) = _RGB32(120, 205, 110)
    palCol(4) = _RGB32(245, 195, 70)
    palCol(5) = _RGB32(190, 125, 225)
    palCol(6) = _RGB32(245, 145, 60)
    palCol(7) = _RGB32(90, 210, 200)
    palCol(8) = _RGB32(225, 225, 225)
END SUB

SUB MakeBackground
    DIM y AS LONG
    _DEST bgImg
    FOR y = 0 TO VPH - 1
        LINE (0, y)-(VPW - 1, y), _RGB32(36 + y * 40 / VPH, 42 + y * 42 / VPH, 58 + y * 40 / VPH)
    NEXT
    _DEST 0
END SUB

SUB AddBtn (id AS STRING, label AS STRING, x AS LONG, y AS LONG, w AS LONG, h AS LONG)
    btnCount = btnCount + 1
    bId(btnCount) = id: bLabel(btnCount) = label
    bX(btnCount) = x: bY(btnCount) = y: bW(btnCount) = w: bH(btnCount) = h
    bMode(btnCount) = btnModeNow
END SUB

SUB AddBtnRow (id AS STRING, label AS STRING, w AS LONG, y AS LONG, x AS LONG)
    AddBtn id, label, x, y, w, 24
    x = x + w + 4
END SUB

SUB SetupButtons
    DIM x AS LONG, y AS LONG
    btnCount = 0
    ' scene toolbar
    btnModeNow = 1
    x = 6: y = 4
    AddBtnRow "new", "New", 46, y, x
    AddBtnRow "open", "Open", 54, y, x
    AddBtnRow "save", "Save", 54, y, x
    x = x + 12
    AddShapeButtons x, y
    AddBtnRow "obj", "Load OBJ", 82, y, x
    x = x + 12
    AddBtnRow "delete", "Delete", 66, y, x
    x = x + 12
    AddBtnRow "maker", "Model Maker", 100, y, x
    x = x + 12
    AddBtnRow "export", "Export PNGs", 106, y, x
    ' timeline
    x = 10: y = TLY + 6
    AddBtnRow "first", "|<", 30, y, x
    AddBtnRow "prev", "<", 30, y, x
    AddBtnRow "play", "Play", 62, y, x
    AddBtnRow "next", ">", 30, y, x
    AddBtnRow "last", ">|", 30, y, x
    x = x + 10
    AddBtnRow "setkey", "Set Key", 70, y, x
    AddBtnRow "delkey", "Del Key", 70, y, x
    x = x + 10
    AddBtnRow "auto", "Auto Key", 82, y, x
    AddBtnRow "ease", "Ease", 50, y, x
    AddBtnRow "loop", "Loop", 50, y, x
    x = x + 10
    AddBtnRow "length", "Length", 62, y, x
    AddBtnRow "fps", "FPS", 42, y, x
    x = x + 10
    AddBtnRow "grid", "Grid", 50, y, x
    AddBtnRow "cull", "Cull", 50, y, x

    ' Model Maker toolbar
    btnModeNow = 2
    x = 6: y = 4
    AddShapeButtons x, y
    x = x + 12
    AddBtnRow "delete", "Delete", 66, y, x
    AddBtnRow "dup", "Duplicate", 86, y, x
    x = x + 12
    AddBtnRow "mopen", "Open Model", 96, y, x
    AddBtnRow "msave", "Save Model", 96, y, x
    x = x + 12
    AddBtnRow "mdone", "Done", 54, y, x
    AddBtnRow "mcancel", "Cancel", 62, y, x
    ' Model Maker bottom row
    x = 10: y = TLY + 6
    AddBtnRow "mrename", "Rename Model", 110, y, x
    x = x + 10
    AddBtnRow "grid", "Grid", 50, y, x
    AddBtnRow "cull", "Cull", 50, y, x

    ' properties panel (both modes)
    btnModeNow = 0
    AddBtn "lock", "", PANX + 74, PropY&(8) + 24, 172, 18
END SUB

SUB AddShapeButtons (x AS LONG, y AS LONG)
    AddBtnRow "cube", "Cube", 54, y, x
    AddBtnRow "sphere", "Sphere", 66, y, x
    AddBtnRow "cylinder", "Cylinder", 82, y, x
    AddBtnRow "cone", "Cone", 54, y, x
    AddBtnRow "torus", "Torus", 62, y, x
    AddBtnRow "pyramid", "Pyramid", 66, y, x
    AddBtnRow "wedge", "Wedge", 54, y, x
END SUB

FUNCTION BtnOn& (i AS LONG)
    SELECT CASE bMode(i)
        CASE 1: BtnOn& = NOT modelMode
        CASE 2: BtnOn& = modelMode
        CASE ELSE
            IF bId(i) = "lock" THEN BtnOn& = (sel > 0) ELSE BtnOn& = -1
    END SELECT
END FUNCTION

'==================================================================
' Meshes
'==================================================================
FUNCTION NewMesh&
    IF numMesh >= MAXMESH THEN meshFull = -1: NewMesh& = 0: EXIT FUNCTION
    numMesh = numMesh + 1
    meshVS(numMesh) = numV + 1: meshVC(numMesh) = 0
    meshFS(numMesh) = numF + 1: meshFC(numMesh) = 0
    NewMesh& = numMesh
END FUNCTION

SUB AddV (x AS SINGLE, y AS SINGLE, z AS SINGLE)
    IF numV >= MAXV THEN meshFull = -1: EXIT SUB
    numV = numV + 1
    MV(numV, 0) = x: MV(numV, 1) = y: MV(numV, 2) = z
    meshVC(numMesh) = meshVC(numMesh) + 1
END SUB

' a, b, c are vertex numbers counted from 0 within the current mesh
SUB AddF (a AS LONG, b AS LONG, c AS LONG)
    IF numF >= MAXF THEN meshFull = -1: EXIT SUB
    numF = numF + 1
    MF(numF, 0) = meshVS(numMesh) + a
    MF(numF, 1) = meshVS(numMesh) + b
    MF(numF, 2) = meshVS(numMesh) + c
    MFC(numF) = curFaceCol
    meshFC(numMesh) = meshFC(numMesh) + 1
END SUB

SUB AddQ (a AS LONG, b AS LONG, c AS LONG, d AS LONG)
    AddF a, b, c
    AddF a, c, d
END SUB

FUNCTION MakePrimitive& (kind AS STRING)
    DIM AS LONG m, i, j, r, s, segs, rings, sides, last, fileStem, a, b
    DIM AS SINGLE phi, th, rr, tr
    m = NewMesh&
    IF m = 0 THEN MakePrimitive& = 0: EXIT FUNCTION
    SELECT CASE kind
        CASE "cube"
            FOR i = 0 TO 7
                AddV -1 + 2 * (i AND 1), -1 + (i AND 2), -1 + (i AND 4) / 2
            NEXT
            AddQ 0, 2, 6, 4: AddQ 1, 3, 7, 5
            AddQ 0, 1, 5, 4: AddQ 2, 3, 7, 6
            AddQ 0, 1, 3, 2: AddQ 4, 5, 7, 6
        CASE "sphere"
            segs = 24: rings = 14
            AddV 0, 1, 0
            FOR r = 1 TO rings - 1
                phi = PI * r / rings
                FOR s = 0 TO segs - 1
                    th = 2 * PI * s / segs
                    AddV SIN(phi) * COS(th), COS(phi), SIN(phi) * SIN(th)
                NEXT
            NEXT
            last = 1 + (rings - 1) * segs
            AddV 0, -1, 0
            FOR s = 0 TO segs - 1
                AddF 0, 1 + s, 1 + (s + 1) MOD segs
            NEXT
            FOR r = 0 TO rings - 3
                FOR s = 0 TO segs - 1
                    a = 1 + r * segs + s
                    b = 1 + r * segs + (s + 1) MOD segs
                    AddQ a, b, b + segs, a + segs
                NEXT
            NEXT
            fileStem = 1 + (rings - 2) * segs
            FOR s = 0 TO segs - 1
                AddF last, fileStem + (s + 1) MOD segs, fileStem + s
            NEXT
        CASE "cylinder"
            segs = 24
            FOR s = 0 TO segs - 1
                th = 2 * PI * s / segs
                AddV COS(th), 1, SIN(th)
            NEXT
            FOR s = 0 TO segs - 1
                th = 2 * PI * s / segs
                AddV COS(th), -1, SIN(th)
            NEXT
            AddV 0, 1, 0
            AddV 0, -1, 0
            FOR s = 0 TO segs - 1
                AddQ s, (s + 1) MOD segs, segs + (s + 1) MOD segs, segs + s
                AddF 2 * segs, s, (s + 1) MOD segs
                AddF 2 * segs + 1, segs + (s + 1) MOD segs, segs + s
            NEXT
        CASE "cone"
            segs = 24
            FOR s = 0 TO segs - 1
                th = 2 * PI * s / segs
                AddV COS(th), -1, SIN(th)
            NEXT
            AddV 0, 1, 0
            AddV 0, -1, 0
            FOR s = 0 TO segs - 1
                AddF segs, s, (s + 1) MOD segs
                AddF segs + 1, (s + 1) MOD segs, s
            NEXT
        CASE "torus"
            segs = 28: sides = 14: tr = 0.7: rr = 0.3
            FOR i = 0 TO segs - 1
                th = 2 * PI * i / segs
                FOR j = 0 TO sides - 1
                    phi = 2 * PI * j / sides
                    AddV (tr + rr * COS(phi)) * COS(th), rr * SIN(phi), (tr + rr * COS(phi)) * SIN(th)
                NEXT
            NEXT
            FOR i = 0 TO segs - 1
                FOR j = 0 TO sides - 1
                    AddQ i * sides + j, ((i + 1) MOD segs) * sides + j, ((i + 1) MOD segs) * sides + (j + 1) MOD sides, i * sides + (j + 1) MOD sides
                NEXT
            NEXT
        CASE "pyramid"
            AddV -1, -1, -1: AddV 1, -1, -1: AddV 1, -1, 1: AddV -1, -1, 1
            AddV 0, 1, 0
            AddQ 0, 1, 2, 3
            AddF 0, 1, 4: AddF 1, 2, 4: AddF 2, 3, 4: AddF 3, 0, 4
        CASE "wedge"
            ' a ramp: full height at the back (-z), down to nothing at the front (+z)
            AddV -1, -1, -1: AddV 1, -1, -1: AddV 1, -1, 1: AddV -1, -1, 1
            AddV -1, 1, -1: AddV 1, 1, -1
            AddQ 0, 1, 2, 3
            AddQ 0, 1, 5, 4
            AddQ 4, 5, 2, 3
            AddF 0, 4, 3: AddF 1, 5, 2
        CASE ELSE
            ' unknown name: fall back to a cube
            numMesh = numMesh - 1
            MakePrimitive& = MakePrimitive&("cube")
            EXIT FUNCTION
    END SELECT
    IF kind = "torus" THEN FixWinding m, tr ELSE FixWinding m, 0
    MakePrimitive& = m
END FUNCTION

' Turn every face so it points outwards. ringR = 0 for solid shapes,
' or the ring radius for a torus.
SUB FixWinding (m AS LONG, ringR AS SINGLE)
    DIM AS LONG i, f, a, b, c
    DIM AS SINGLE cx, cy, cz, fx, fy, fz, ux, uy, uz, vx, vy, vz, nx, ny, nz, l
    cx = 0: cy = 0: cz = 0
    FOR i = meshVS(m) TO meshVS(m) + meshVC(m) - 1
        cx = cx + MV(i, 0): cy = cy + MV(i, 1): cz = cz + MV(i, 2)
    NEXT
    IF meshVC(m) > 0 THEN cx = cx / meshVC(m): cy = cy / meshVC(m): cz = cz / meshVC(m)
    FOR f = meshFS(m) TO meshFS(m) + meshFC(m) - 1
        a = MF(f, 0): b = MF(f, 1): c = MF(f, 2)
        fx = (MV(a, 0) + MV(b, 0) + MV(c, 0)) / 3
        fy = (MV(a, 1) + MV(b, 1) + MV(c, 1)) / 3
        fz = (MV(a, 2) + MV(b, 2) + MV(c, 2)) / 3
        IF ringR > 0 THEN
            l = SQR(fx * fx + fz * fz)
            IF l > 0.0001 THEN cx = ringR * fx / l: cz = ringR * fz / l: cy = 0
        END IF
        ux = MV(b, 0) - MV(a, 0): uy = MV(b, 1) - MV(a, 1): uz = MV(b, 2) - MV(a, 2)
        vx = MV(c, 0) - MV(a, 0): vy = MV(c, 1) - MV(a, 1): vz = MV(c, 2) - MV(a, 2)
        nx = uy * vz - uz * vy: ny = uz * vx - ux * vz: nz = ux * vy - uy * vx
        IF nx * (fx - cx) + ny * (fy - cy) + nz * (fz - cz) < 0 THEN SWAP MF(f, 1), MF(f, 2)
    NEXT
END SUB

FUNCTION NextTok$ (s AS STRING, p AS LONG)
    DIM AS LONG n, st
    DIM ch AS STRING
    n = LEN(s)
    DO WHILE p <= n
        ch = MID$(s, p, 1)
        IF ch <> " " AND ch <> CHR$(9) THEN EXIT DO
        p = p + 1
    LOOP
    st = p
    DO WHILE p <= n
        ch = MID$(s, p, 1)
        IF ch = " " OR ch = CHR$(9) THEN EXIT DO
        p = p + 1
    LOOP
    NextTok$ = MID$(s, st, p - st)
END FUNCTION

' Loads a Wavefront .obj file, centres it and scales it to fit a 2x2x2 box.
FUNCTION LoadOBJMesh& (path AS STRING)
    DIM AS LONG ff, m, i, f, cnt, k, sl, p, bad, lc
    DIM idx(0 TO 63) AS LONG
    DIM AS SINGLE x, y, z, mnX, mnY, mnZ, mxX, mxY, mxZ, sc, cx, cy, cz, d
    DIM AS STRING l, tok
    LoadOBJMesh& = 0
    IF _FILEEXISTS(path) = 0 THEN EXIT FUNCTION
    m = NewMesh&
    IF m = 0 THEN EXIT FUNCTION
    curFaceCol = 0: mtlCount = 0
    ff = FREEFILE
    OPEN path FOR INPUT AS #ff
    DO UNTIL EOF(ff)
        LINE INPUT #ff, l
        lc = lc + 1
        p = 1
        tok = NextTok$(l, p)
        IF tok = "v" THEN
            x = VAL(NextTok$(l, p)): y = VAL(NextTok$(l, p)): z = VAL(NextTok$(l, p))
            AddV x, y, z
        ELSEIF tok = "f" THEN
            cnt = 0
            DO
                tok = NextTok$(l, p)
                IF tok = "" THEN EXIT DO
                tok = _TRIM$(tok)
                IF tok = "" THEN EXIT DO
                sl = INSTR(tok, "/")
                IF sl > 0 THEN tok = LEFT$(tok, sl - 1)
                k = VAL(tok)
                IF k < 0 THEN k = meshVC(m) + k + 1
                IF cnt <= 63 THEN idx(cnt) = k - 1: cnt = cnt + 1
            LOOP
            FOR i = 1 TO cnt - 2
                AddF idx(0), idx(i), idx(i + 1)
            NEXT
        ELSEIF tok = "mtllib" THEN
            ReadMTL DirOf$(path) + _TRIM$(MID$(l, p))
        ELSEIF tok = "usemtl" THEN
            tok = _TRIM$(MID$(l, p))
            curFaceCol = 0
            FOR i = 1 TO mtlCount
                IF mtlName(i) = tok THEN curFaceCol = mtlCol(i): EXIT FOR
            NEXT
        END IF
        IF meshFull THEN EXIT DO
        IF (lc AND 8191) = 0 THEN
            ShowProgress "Loading model... " + LTRIM$(STR$(meshFC(m))) + " triangles", -1
        END IF
    LOOP
    CLOSE #ff
    curFaceCol = 0

    IF meshVC(m) = 0 OR meshFC(m) = 0 THEN
        ' nothing usable - undo
        numV = meshVS(m) - 1: numF = meshFS(m) - 1: numMesh = numMesh - 1
        EXIT FUNCTION
    END IF

    ' drop faces that point at vertices that don't exist
    FOR f = meshFS(m) TO meshFS(m) + meshFC(m) - 1
        bad = 0
        FOR i = 0 TO 2
            IF MF(f, i) < meshVS(m) OR MF(f, i) > meshVS(m) + meshVC(m) - 1 THEN bad = -1
        NEXT
        IF bad THEN MF(f, 0) = meshVS(m): MF(f, 1) = meshVS(m): MF(f, 2) = meshVS(m)
    NEXT

    ' centre and fit into a 2 x 2 x 2 box
    mnX = 1E+30: mnY = 1E+30: mnZ = 1E+30
    mxX = -1E+30: mxY = -1E+30: mxZ = -1E+30
    FOR i = meshVS(m) TO meshVS(m) + meshVC(m) - 1
        IF MV(i, 0) < mnX THEN mnX = MV(i, 0)
        IF MV(i, 1) < mnY THEN mnY = MV(i, 1)
        IF MV(i, 2) < mnZ THEN mnZ = MV(i, 2)
        IF MV(i, 0) > mxX THEN mxX = MV(i, 0)
        IF MV(i, 1) > mxY THEN mxY = MV(i, 1)
        IF MV(i, 2) > mxZ THEN mxZ = MV(i, 2)
    NEXT
    cx = (mnX + mxX) / 2: cy = (mnY + mxY) / 2: cz = (mnZ + mxZ) / 2
    d = mxX - mnX
    IF mxY - mnY > d THEN d = mxY - mnY
    IF mxZ - mnZ > d THEN d = mxZ - mnZ
    IF d < 0.000001 THEN d = 1
    sc = 2 / d
    FOR i = meshVS(m) TO meshVS(m) + meshVC(m) - 1
        MV(i, 0) = (MV(i, 0) - cx) * sc
        MV(i, 1) = (MV(i, 1) - cy) * sc
        MV(i, 2) = (MV(i, 2) - cz) * sc
    NEXT
    LoadOBJMesh& = m
END FUNCTION

FUNCTION DirOf$ (path AS STRING)
    DIM i AS LONG
    DirOf$ = ""
    FOR i = LEN(path) TO 1 STEP -1
        IF MID$(path, i, 1) = "/" OR MID$(path, i, 1) = "\" THEN DirOf$ = LEFT$(path, i): EXIT FUNCTION
    NEXT
END FUNCTION

FUNCTION StemOf$ (path AS STRING)
    DIM s AS STRING
    s = MID$(path, LEN(DirOf$(path)) + 1)
    IF LCASE$(RIGHT$(s, 4)) = ".obj" THEN s = LEFT$(s, LEN(s) - 4)
    StemOf$ = s
END FUNCTION

' Reads the colours (Kd) from a .mtl material file that goes with an .obj
SUB ReadMTL (path AS STRING)
    DIM AS LONG ff, p
    DIM AS STRING l, tok
    DIM AS SINGLE r, g, b
    IF _FILEEXISTS(path) = 0 THEN EXIT SUB
    ff = FREEFILE
    OPEN path FOR INPUT AS #ff
    DO UNTIL EOF(ff)
        LINE INPUT #ff, l
        p = 1
        tok = NextTok$(l, p)
        IF tok = "newmtl" AND mtlCount < 64 THEN
            mtlCount = mtlCount + 1
            mtlName(mtlCount) = _TRIM$(MID$(l, p))
            mtlCol(mtlCount) = _RGB32(200, 200, 200)
        ELSEIF tok = "Kd" AND mtlCount > 0 THEN
            r = VAL(NextTok$(l, p)): g = VAL(NextTok$(l, p)): b = VAL(NextTok$(l, p))
            mtlCol(mtlCount) = _RGB32(r * 255, g * 255, b * 255)
        END IF
    LOOP
    CLOSE #ff
END SUB

' Primitive shapes are made once and shared by every object that uses them.
FUNCTION GetPrim& (kind AS STRING)
    DIM AS LONG i, m
    FOR i = 1 TO cacheCount
        IF cacheKind(i) = kind THEN GetPrim& = cacheMesh(i): EXIT FUNCTION
    NEXT
    curFaceCol = 0
    m = MakePrimitive&(kind)
    IF m > 0 AND cacheCount < MAXPARTKIND THEN
        cacheCount = cacheCount + 1
        cacheKind(cacheCount) = kind: cacheMesh(cacheCount) = m
    END IF
    GetPrim& = m
END FUNCTION

FUNCTION MeshFromSource& (src AS STRING)
    IF LEFT$(src, 5) = "prim:" THEN
        MeshFromSource& = GetPrim&(MID$(src, 6))
    ELSEIF LEFT$(src, 6) = "model:" THEN
        MeshFromSource& = BakeRecipe&(src)
    ELSE
        MeshFromSource& = LoadOBJMesh&(src)
    END IF
END FUNCTION

' Throws away meshes nothing uses any more, so editing models over and
' over doesn't fill up the mesh store.
SUB CompactMeshes
    DIM AS LONG used(1 TO MAXMESH), remap(0 TO MAXMESH)
    DIM AS LONG i, m, f, k, newV, newF, newM, vs, vc, fs, fc, shift1
    FOR i = 1 TO objCount
        IF objMesh(i) > 0 THEN used(objMesh(i)) = -1
    NEXT
    IF modelMode THEN
        FOR i = 1 TO bkCount
            IF bkMesh(i) > 0 THEN used(bkMesh(i)) = -1
        NEXT
    END IF
    FOR i = 1 TO cacheCount
        IF cacheMesh(i) > 0 THEN used(cacheMesh(i)) = -1
    NEXT
    newV = 0: newF = 0: newM = 0
    FOR m = 1 TO numMesh
        IF used(m) THEN
            vs = meshVS(m): vc = meshVC(m): fs = meshFS(m): fc = meshFC(m)
            newM = newM + 1: remap(m) = newM
            shift1 = (newV + 1) - vs
            FOR i = vs TO vs + vc - 1
                newV = newV + 1
                MV(newV, 0) = MV(i, 0): MV(newV, 1) = MV(i, 1): MV(newV, 2) = MV(i, 2)
            NEXT
            FOR f = fs TO fs + fc - 1
                newF = newF + 1
                FOR k = 0 TO 2: MF(newF, k) = MF(f, k) + shift1: NEXT
                MFC(newF) = MFC(f)
            NEXT
            meshVS(newM) = newV - vc + 1: meshVC(newM) = vc
            meshFS(newM) = newF - fc + 1: meshFC(newM) = fc
        END IF
    NEXT
    numV = newV: numF = newF: numMesh = newM: meshFull = 0
    FOR i = 1 TO objCount: objMesh(i) = remap(objMesh(i)): NEXT
    IF modelMode THEN
        FOR i = 1 TO bkCount: bkMesh(i) = remap(bkMesh(i)): NEXT
    END IF
    FOR i = 1 TO cacheCount: cacheMesh(i) = remap(cacheMesh(i)): NEXT
END SUB

'==================================================================
' Model recipes
' A model is stored as a list of parts:  model:kind,colour,9 values/...
' so scenes can rebuild it and the Model Maker can edit it again.
'==================================================================
FUNCTION Fld$ (s AS STRING, n AS LONG, sep AS STRING)
    DIM AS LONG i, p, q
    p = 1
    FOR i = 1 TO n - 1
        q = INSTR(p, s, sep)
        IF q = 0 THEN Fld$ = "": EXIT FUNCTION
        p = q + 1
    NEXT
    q = INSTR(p, s, sep)
    IF q = 0 THEN Fld$ = MID$(s, p) ELSE Fld$ = MID$(s, p, q - p)
END FUNCTION

FUNCTION CountFlds& (s AS STRING, sep AS STRING)
    DIM AS LONG n, p
    IF s = "" THEN CountFlds& = 0: EXIT FUNCTION
    n = 1: p = INSTR(s, sep)
    DO WHILE p > 0
        n = n + 1: p = INSTR(p + 1, s, sep)
    LOOP
    CountFlds& = n
END FUNCTION

FUNCTION Num$ (v AS SINGLE)
    Num$ = LTRIM$(STR$(INT(v * 10000 + 0.5) / 10000))
END FUNCTION

FUNCTION PartText$ (o AS LONG)
    DIM s AS STRING
    DIM p AS LONG
    s = MID$(objSrc(o), 6) + "," + HEX$(objCol(o) AND &HFFFFFF)
    FOR p = 0 TO 8
        s = s + "," + Num$(ov(o, p))
    NEXT
    PartText$ = s
END FUNCTION

FUNCTION BuildRecipe$
    DIM s AS STRING
    DIM o AS LONG
    s = "model:"
    FOR o = 1 TO objCount
        IF o > 1 THEN s = s + "/"
        s = s + PartText$(o)
    NEXT
    BuildRecipe$ = s
END FUNCTION

FUNCTION PrettyKind$ (kind AS STRING)
    PrettyKind$ = UCASE$(LEFT$(kind, 1)) + MID$(kind, 2)
END FUNCTION

FUNCTION RecipeColour~& (recipe AS STRING, n AS LONG)
    RecipeColour~& = VAL("&H" + Fld$(Fld$(MID$(recipe, 7), n, "/"), 2, ",")) OR &HFF000000~&
END FUNCTION

' Builds one mesh from all the parts of a recipe, each with its own colour.
FUNCTION BakeRecipe& (recipe AS STRING)
    DIM AS STRING body, part, kind
    DIM AS LONG n, i, j, pm, m, vbase, f, p
    DIM v(8) AS SINGLE
    DIM AS SINGLE x, y, z, t, cxr, sxr, cyr, syr, czr, szr
    BakeRecipe& = 0
    IF numV > MAXV \ 2 OR numMesh > MAXMESH - 20 THEN CompactMeshes
    body = MID$(recipe, 7)
    n = CountFlds&(body, "/")
    ' make sure every primitive exists before starting the new mesh
    FOR i = 1 TO n
        pm = GetPrim&(Fld$(Fld$(body, i, "/"), 1, ","))
    NEXT
    m = NewMesh&
    IF m = 0 THEN EXIT FUNCTION
    FOR i = 1 TO n
        part = Fld$(body, i, "/")
        kind = Fld$(part, 1, ",")
        pm = GetPrim&(kind)
        IF pm > 0 THEN
            FOR p = 0 TO 8: v(p) = VAL(Fld$(part, p + 3, ",")): NEXT
            cxr = COS(v(3) * PI / 180): sxr = SIN(v(3) * PI / 180)
            cyr = COS(v(4) * PI / 180): syr = SIN(v(4) * PI / 180)
            czr = COS(v(5) * PI / 180): szr = SIN(v(5) * PI / 180)
            vbase = meshVC(m)
            FOR j = meshVS(pm) TO meshVS(pm) + meshVC(pm) - 1
                x = MV(j, 0) * v(6): y = MV(j, 1) * v(7): z = MV(j, 2) * v(8)
                t = y * cxr - z * sxr: z = y * sxr + z * cxr: y = t
                t = x * cyr + z * syr: z = -x * syr + z * cyr: x = t
                t = x * czr - y * szr: y = x * szr + y * czr: x = t
                AddV x + v(0), y + v(1), z + v(2)
            NEXT
            curFaceCol = VAL("&H" + Fld$(part, 2, ",")) OR &HFF000000~&
            FOR f = meshFS(pm) TO meshFS(pm) + meshFC(pm) - 1
                AddF vbase + MF(f, 0) - meshVS(pm), vbase + MF(f, 1) - meshVS(pm), vbase + MF(f, 2) - meshVS(pm)
            NEXT
            curFaceCol = 0
        END IF
    NEXT
    BakeRecipe& = m
END FUNCTION

' If an .obj was saved by the Model Maker, returns its recipe (else "").
FUNCTION ObjRecipe$ (path AS STRING)
    DIM AS LONG ff, n
    DIM AS STRING l, r
    ObjRecipe$ = ""
    IF _FILEEXISTS(path) = 0 THEN EXIT FUNCTION
    r = "": n = 0
    ff = FREEFILE
    OPEN path FOR INPUT AS #ff
    DO UNTIL EOF(ff)
        LINE INPUT #ff, l
        IF RIGHT$(l, 1) = CHR$(13) THEN l = LEFT$(l, LEN(l) - 1)
        IF LEFT$(l, 10) = "# pmparts " THEN
            IF n > 0 THEN r = r + "/"
            r = r + MID$(l, 11): n = n + 1
        ELSEIF LEFT$(l, 2) = "v " THEN
            EXIT DO
        END IF
    LOOP
    CLOSE #ff
    IF n > 0 THEN ObjRecipe$ = "model:" + r
END FUNCTION

FUNCTION Hex6$ (c AS _UNSIGNED LONG)
    Hex6$ = RIGHT$("000000" + HEX$(c AND &HFFFFFF), 6)
END FUNCTION

' Saves a model as .obj + .mtl (colours), readable by Blender and others.
SUB SaveModelObj (f AS STRING, recipe AS STRING, title AS STRING)
    DIM AS LONG m, ff, i, nc, k, found, vOff
    DIM AS STRING mtlPath, body
    DIM cols(1 TO 64) AS _UNSIGNED LONG
    DIM lastC AS _UNSIGNED LONG
    m = BakeRecipe&(recipe)
    IF m = 0 THEN Status "Couldn't build the model.": EXIT SUB
    mtlPath = LEFT$(f, LEN(f) - 4) + ".mtl"
    nc = 0
    FOR i = meshFS(m) TO meshFS(m) + meshFC(m) - 1
        found = 0
        FOR k = 1 TO nc
            IF cols(k) = MFC(i) THEN found = -1: EXIT FOR
        NEXT
        IF NOT found AND nc < 64 THEN nc = nc + 1: cols(nc) = MFC(i)
    NEXT
    ff = FREEFILE
    OPEN mtlPath FOR OUTPUT AS #ff
    PRINT #ff, "# PolyMotion model colours"
    FOR k = 1 TO nc
        PRINT #ff, "newmtl c_" + Hex6$(cols(k))
        PRINT #ff, "Kd " + Num$(_RED32(cols(k)) / 255) + " " + Num$(_GREEN32(cols(k)) / 255) + " " + Num$(_BLUE32(cols(k)) / 255)
    NEXT
    CLOSE #ff
    ff = FREEFILE
    OPEN f FOR OUTPUT AS #ff
    PRINT #ff, "# PolyMotion model: " + title
    body = MID$(recipe, 7)
    FOR i = 1 TO CountFlds&(body, "/")
        PRINT #ff, "# pmparts " + Fld$(body, i, "/")
    NEXT
    PRINT #ff, "mtllib " + MID$(mtlPath, LEN(DirOf$(mtlPath)) + 1)
    PRINT #ff, "o " + title
    FOR i = meshVS(m) TO meshVS(m) + meshVC(m) - 1
        PRINT #ff, "v " + Num$(MV(i, 0)) + " " + Num$(MV(i, 1)) + " " + Num$(MV(i, 2))
    NEXT
    vOff = meshVS(m) - 1
    lastC = 1
    FOR i = meshFS(m) TO meshFS(m) + meshFC(m) - 1
        IF MFC(i) <> lastC THEN PRINT #ff, "usemtl c_" + Hex6$(MFC(i)): lastC = MFC(i)
        PRINT #ff, "f" + STR$(MF(i, 0) - vOff) + STR$(MF(i, 1) - vOff) + STR$(MF(i, 2) - vOff)
    NEXT
    CLOSE #ff
    Status "Saved " + MID$(f, LEN(DirOf$(f)) + 1) + " (and its colours in a .mtl file)."
END SUB

'==================================================================
' Objects
'==================================================================
FUNCTION NameExists& (n AS STRING)
    DIM i AS LONG
    NameExists& = 0
    FOR i = 1 TO objCount
        IF LCASE$(objName(i)) = LCASE$(n) THEN NameExists& = -1: EXIT FUNCTION
    NEXT
END FUNCTION

SUB NewObject (src AS STRING, m AS LONG, baseName AS STRING)
    DIM AS LONG o, n, p
    n = 1
    DO WHILE NameExists&(baseName + STR$(n))
        n = n + 1
    LOOP
    objCount = objCount + 1
    o = objCount
    objName(o) = baseName + STR$(n)
    objSrc(o) = src
    objMesh(o) = m
    objCol(o) = palCol(((o - 1) MOD 8) + 1)
    FOR p = 0 TO 8
        ov(o, p) = 0
    NEXT
    ov(o, 6) = 1: ov(o, 7) = 1: ov(o, 8) = 1
    ' spread new objects out so they don't sit inside each other
    SELECT CASE (o - 1) MOD 5
        CASE 0: ov(o, 0) = 0
        CASE 1: ov(o, 0) = 2.5
        CASE 2: ov(o, 0) = -2.5
        CASE 3: ov(o, 0) = 5
        CASE 4: ov(o, 0) = -5
    END SELECT
    ov(o, 1) = 1
    ov(o, 2) = -((o - 1) \ 5) * 2.5
    keyCount(o) = 0
    sel = o
    dirty = -1
END SUB

SUB AddShape (kind AS STRING)
    DIM m AS LONG
    IF objCount >= MAXOBJ THEN
        IF modelMode THEN Status "A model can have up to" + STR$(MAXOBJ) + " parts." ELSE Status "You can have up to" + STR$(MAXOBJ) + " objects."
        EXIT SUB
    END IF
    m = GetPrim&(kind)
    IF m = 0 THEN Status "Out of room for more shapes.": EXIT SUB
    NewObject "prim:" + kind, m, PrettyKind$(kind)
    IF modelMode THEN
        ' parts start in the middle, sitting on the ground
        ov(objCount, 0) = 0: ov(objCount, 1) = 1: ov(objCount, 2) = 0
        modelDirty = -1
        Status "Added " + objName(objCount) + ". Drag it into place, and set its size and colour in the panel."
    ELSE
        Status "Added " + objName(objCount) + ". Drag it in the view, or change it in the panel."
    END IF
END SUB

SUB AddOBJ
    DIM f AS STRING
    IF objCount >= MAXOBJ THEN Status "You can have up to" + STR$(MAXOBJ) + " objects.": EXIT SUB
    f = _OPENFILEDIALOG$("Load OBJ model", "", "*.obj|*.OBJ", "Wavefront OBJ models")
    IF f <> "" THEN AddOBJFile f
END SUB

SUB AddOBJFile (f AS STRING)
    DIM AS STRING bn, r
    DIM AS LONG m, plain
    bn = LEFT$(StemOf$(f), 20)
    r = ObjRecipe$(f)
    IF r <> "" THEN
        ' made in the Model Maker: rebuild it from its parts so it stays editable
        m = BakeRecipe&(r)
        IF m = 0 THEN Status "Couldn't build that model.": EXIT SUB
        plain = NOT NameExists&(bn)
        NewObject r, m, bn
        IF plain THEN objName(objCount) = bn
        ov(objCount, 1) = 0
        objCol(objCount) = RecipeColour~&(r, 1)
        Status "Loaded model " + objName(objCount) + ". Select it and press Model Maker to edit it."
        EXIT SUB
    END IF
    meshFull = 0
    m = LoadOBJMesh&(f)
    IF m = 0 THEN
        _MESSAGEBOX "PolyMotion", "Couldn't read any triangles from that file.", "error"
        EXIT SUB
    END IF
    NewObject f, m, LEFT$(bn, 16)
    IF meshFull THEN
        Status "Model was too big and has been cut short (" + LTRIM$(STR$(meshFC(m))) + " triangles)."
    ELSE
        Status "Loaded " + objName(objCount) + " (" + LTRIM$(STR$(meshFC(m))) + " triangles)."
    END IF
END SUB

FUNCTION IsModel& (o AS LONG)
    IsModel& = 0
    IF o < 1 OR o > objCount THEN EXIT FUNCTION
    IsModel& = (LEFT$(objSrc(o), 6) = "model:")
END FUNCTION

'==================================================================
' Model Maker
'==================================================================
SUB BackupScene
    DIM AS LONG o, k, p
    bkCount = objCount: bkSel = sel: bkDirty = dirty: bkFrame = curFrame
    FOR o = 1 TO objCount
        bkName(o) = objName(o): bkSrc(o) = objSrc(o): bkMesh(o) = objMesh(o): bkCol(o) = objCol(o)
        FOR p = 0 TO 8: bkV(o, p) = ov(o, p): NEXT
        bkKeyCount(o) = keyCount(o)
        FOR k = 1 TO keyCount(o)
            bkKeyFr(o, k) = keyFr(o, k)
            FOR p = 0 TO 8: bkKeyV(o, k, p) = keyV(o, k, p): NEXT
        NEXT
    NEXT
    bkCam(0) = camYaw: bkCam(1) = camPitch: bkCam(2) = camDist
    bkCam(3) = camTX: bkCam(4) = camTY: bkCam(5) = camTZ
END SUB

SUB RestoreScene
    DIM AS LONG o, k, p
    objCount = bkCount: sel = bkSel: dirty = bkDirty: curFrame = bkFrame
    FOR o = 1 TO objCount
        objName(o) = bkName(o): objSrc(o) = bkSrc(o): objMesh(o) = bkMesh(o): objCol(o) = bkCol(o)
        FOR p = 0 TO 8: ov(o, p) = bkV(o, p): NEXT
        keyCount(o) = bkKeyCount(o)
        FOR k = 1 TO keyCount(o)
            keyFr(o, k) = bkKeyFr(o, k)
            FOR p = 0 TO 8: keyV(o, k, p) = bkKeyV(o, k, p): NEXT
        NEXT
    NEXT
    camYaw = bkCam(0): camPitch = bkCam(1): camDist = bkCam(2)
    camTX = bkCam(3): camTY = bkCam(4): camTZ = bkCam(5)
    listTop = 0
END SUB

SUB LoadRecipeParts (recipe AS STRING)
    DIM AS STRING body, part, kind
    DIM AS LONG i, n, m, p
    objCount = 0: sel = 0: listTop = 0
    body = MID$(recipe, 7)
    n = CountFlds&(body, "/")
    FOR i = 1 TO n
        IF objCount >= MAXOBJ THEN EXIT FOR
        part = Fld$(body, i, "/")
        kind = Fld$(part, 1, ",")
        m = GetPrim&(kind)
        IF m > 0 THEN
            NewObject "prim:" + kind, m, PrettyKind$(kind)
            objCol(objCount) = VAL("&H" + Fld$(part, 2, ",")) OR &HFF000000~&
            FOR p = 0 TO 8: ov(objCount, p) = VAL(Fld$(part, p + 3, ",")): NEXT
        END IF
    NEXT
    IF objCount > 0 THEN sel = 1
END SUB

SUB EnterModelMaker
    DIM recipe AS STRING
    playing = 0
    IF IsModel&(sel) THEN
        editTarget = sel: recipe = objSrc(sel): modelName = objName(sel)
    ELSE
        editTarget = 0: recipe = "": modelName = "Model"
    END IF
    BackupScene
    modelMode = -1
    objCount = 0: sel = 0: listTop = 0
    camYaw = 30: camPitch = 20: camDist = 9
    camTX = 0: camTY = 1: camTZ = 0
    IF recipe <> "" THEN LoadRecipeParts recipe
    modelDirty = 0
    IF editTarget THEN
        Status "Editing " + modelName + ". Press Done to update it in the scene."
    ELSE
        Status "Add shapes from the toolbar and arrange them. Press Done to add the model to the scene."
    END IF
END SUB

' keep = -1 for Done (use the model), 0 for Cancel
SUB LeaveModelMaker (keep AS LONG)
    DIM AS STRING recipe
    DIM AS LONG m, plain, o
    DIM firstCol AS _UNSIGNED LONG
    IF keep THEN
        IF objCount = 0 THEN Status "Add some shapes first, or press Cancel.": EXIT SUB
        IF editTarget = 0 AND bkCount >= MAXOBJ THEN
            _MESSAGEBOX "PolyMotion", "The scene is full (" + LTRIM$(STR$(MAXOBJ)) + " objects). Use Save Model to keep this model, then make room in the scene.", "warning"
            EXIT SUB
        END IF
        recipe = BuildRecipe$
        firstCol = objCol(1)
    ELSE
        IF modelDirty THEN
            IF _MESSAGEBOX("PolyMotion", "Throw away the changes to this model?", "yesno", "question", 0) <> 1 THEN EXIT SUB
        END IF
    END IF
    RestoreScene
    modelMode = 0
    IF keep THEN
        m = BakeRecipe&(recipe)
        IF editTarget > 0 THEN
            o = editTarget
            objSrc(o) = recipe: objMesh(o) = m: objCol(o) = firstCol
            objName(o) = modelName
            sel = o
            Status modelName + " updated. Its keyframes are unchanged."
        ELSE
            plain = NOT NameExists&(modelName)
            NewObject recipe, m, modelName
            IF plain THEN objName(objCount) = modelName
            ov(objCount, 1) = 0
            objCol(objCount) = firstCol
            Status objName(objCount) + " added to the scene - animate it like any other object."
        END IF
        dirty = -1
    ELSE
        Status "Model Maker closed without changes."
    END IF
END SUB

SUB DuplicatePart
    DIM AS LONG o, n
    IF sel = 0 THEN Status "Select a part first.": EXIT SUB
    IF objCount >= MAXOBJ THEN Status "A model can have up to" + STR$(MAXOBJ) + " parts.": EXIT SUB
    objCount = objCount + 1: o = objCount
    CopyObj o, sel
    keyCount(o) = 0
    n = 1
    DO WHILE NameExists&(PrettyKind$(MID$(objSrc(o), 6)) + STR$(n))
        n = n + 1
    LOOP
    objName(o) = PrettyKind$(MID$(objSrc(o), 6)) + STR$(n)
    ov(o, 0) = ov(o, 0) + 0.5
    sel = o: modelDirty = -1
    Status "Copied. The copy is a little to the right - drag it where you want it."
END SUB

SUB CopyObj (d AS LONG, s AS LONG)
    DIM AS LONG p, k
    objName(d) = objName(s): objSrc(d) = objSrc(s)
    objMesh(d) = objMesh(s): objCol(d) = objCol(s)
    FOR p = 0 TO 8
        ov(d, p) = ov(s, p)
    NEXT
    keyCount(d) = keyCount(s)
    FOR k = 1 TO keyCount(s)
        keyFr(d, k) = keyFr(s, k)
        FOR p = 0 TO 8
            keyV(d, k, p) = keyV(s, k, p)
        NEXT
    NEXT
END SUB

SUB DeleteSelected
    DIM o AS LONG
    IF sel = 0 THEN Status "Select an object first.": EXIT SUB
    IF modelMode THEN
        IF _MESSAGEBOX("PolyMotion", "Delete the part " + objName(sel) + "?", "yesno", "question", 0) <> 1 THEN EXIT SUB
        modelDirty = -1
    ELSE
        IF _MESSAGEBOX("PolyMotion", "Delete " + objName(sel) + " and its keyframes?", "yesno", "question", 0) <> 1 THEN EXIT SUB
    END IF
    FOR o = sel TO objCount - 1
        CopyObj o, o + 1
    NEXT
    objCount = objCount - 1
    IF sel > objCount THEN sel = objCount
    dirty = -1
END SUB

'==================================================================
' Keyframes
'==================================================================
FUNCTION HasKeyAt& (o AS LONG, f AS LONG)
    DIM i AS LONG
    HasKeyAt& = 0
    FOR i = 1 TO keyCount(o)
        IF keyFr(o, i) = f THEN HasKeyAt& = i: EXIT FUNCTION
    NEXT
END FUNCTION

SUB SetKey (o AS LONG, f AS LONG)
    DIM AS LONG i, j, p
    i = HasKeyAt&(o, f)
    IF i > 0 THEN
        FOR p = 0 TO 8
            keyV(o, i, p) = ov(o, p)
        NEXT
        EXIT SUB
    END IF
    IF keyCount(o) >= MAXKEY THEN Status "Too many keyframes on this object.": EXIT SUB
    i = 1
    DO WHILE i <= keyCount(o)
        IF keyFr(o, i) > f THEN EXIT DO
        i = i + 1
    LOOP
    FOR j = keyCount(o) TO i STEP -1
        keyFr(o, j + 1) = keyFr(o, j)
        FOR p = 0 TO 8
            keyV(o, j + 1, p) = keyV(o, j, p)
        NEXT
    NEXT
    keyFr(o, i) = f
    FOR p = 0 TO 8
        keyV(o, i, p) = ov(o, p)
    NEXT
    keyCount(o) = keyCount(o) + 1
    dirty = -1
END SUB

SUB DelKey (o AS LONG, f AS LONG)
    DIM AS LONG i, j, p
    i = HasKeyAt&(o, f)
    IF i = 0 THEN Status "No keyframe on this frame.": EXIT SUB
    FOR j = i TO keyCount(o) - 1
        keyFr(o, j) = keyFr(o, j + 1)
        FOR p = 0 TO 8
            keyV(o, j, p) = keyV(o, j + 1, p)
        NEXT
    NEXT
    keyCount(o) = keyCount(o) - 1
    dirty = -1
    Evaluate o, curFrame
    Status "Keyframe deleted."
END SUB

SUB Evaluate (o AS LONG, f AS LONG)
    DIM AS LONG n, i, p
    DIM t AS SINGLE
    n = keyCount(o)
    IF n = 0 THEN EXIT SUB
    IF f <= keyFr(o, 1) THEN
        FOR p = 0 TO 8: ov(o, p) = keyV(o, 1, p): NEXT
        EXIT SUB
    END IF
    IF f >= keyFr(o, n) THEN
        FOR p = 0 TO 8: ov(o, p) = keyV(o, n, p): NEXT
        EXIT SUB
    END IF
    FOR i = 1 TO n - 1
        IF f >= keyFr(o, i) AND f < keyFr(o, i + 1) THEN
            t = (f - keyFr(o, i)) / (keyFr(o, i + 1) - keyFr(o, i))
            IF easeOn THEN t = t * t * (3 - 2 * t)
            FOR p = 0 TO 8
                ov(o, p) = keyV(o, i, p) + (keyV(o, i + 1, p) - keyV(o, i, p)) * t
            NEXT
            EXIT SUB
        END IF
    NEXT
END SUB

SUB UpdateFrame
    DIM o AS LONG
    FOR o = 1 TO objCount
        Evaluate o, curFrame
    NEXT
END SUB

SUB GoFrame (f AS LONG)
    DIM n AS LONG
    n = f
    IF n < 0 THEN n = 0
    IF n > endFrame THEN n = endFrame
    curFrame = n
    UpdateFrame
END SUB

SUB AfterEdit (o AS LONG)
    IF modelMode THEN modelDirty = -1: EXIT SUB
    dirty = -1
    IF autoKey THEN
        SetKey o, curFrame
    ELSEIF keyCount(o) > 0 THEN
        Status "Not keyed yet - press K (or Set Key) to keep this change."
    END IF
END SUB

SUB ChangeValue (o AS LONG, p AS LONG, v AS SINGLE)
    DIM nv AS SINGLE
    IF o < 1 THEN EXIT SUB
    nv = v
    IF p >= 6 AND nv < 0.01 THEN nv = 0.01
    IF p >= 6 AND lockScale THEN
        ov(o, 6) = nv: ov(o, 7) = nv: ov(o, 8) = nv
    ELSE
        ov(o, p) = nv
    END IF
    AfterEdit o
END SUB

'==================================================================
' Playback
'==================================================================
SUB TogglePlay
    playing = NOT playing
    IF playing THEN
        IF curFrame >= endFrame THEN curFrame = 0
        lastTick = TIMER(.001)
    END IF
END SUB

SUB AdvancePlayback
    DIM AS DOUBLE t, stepT
    t = TIMER(.001)
    IF t < lastTick THEN lastTick = t
    stepT = 1# / fpsRate
    DO WHILE t - lastTick >= stepT
        lastTick = lastTick + stepT
        curFrame = curFrame + 1
        IF curFrame > endFrame THEN
            IF loopOn THEN
                curFrame = 0
            ELSE
                curFrame = endFrame: playing = 0: EXIT DO
            END IF
        END IF
    LOOP
    UpdateFrame
END SUB

'==================================================================
' Camera and rendering
'==================================================================
SUB SetupCamera
    DIM AS SINGLE cp, l
    cp = COS(camPitch * PI / 180)
    eyeX = camTX + camDist * cp * SIN(camYaw * PI / 180)
    eyeY = camTY + camDist * SIN(camPitch * PI / 180)
    eyeZ = camTZ + camDist * cp * COS(camYaw * PI / 180)
    fwX = camTX - eyeX: fwY = camTY - eyeY: fwZ = camTZ - eyeZ
    l = SQR(fwX * fwX + fwY * fwY + fwZ * fwZ)
    fwX = fwX / l: fwY = fwY / l: fwZ = fwZ / l
    rgX = -fwZ: rgY = 0: rgZ = fwX
    l = SQR(rgX * rgX + rgZ * rgZ)
    IF l < 0.00001 THEN l = 0.00001
    rgX = rgX / l: rgZ = rgZ / l
    upX = rgY * fwZ - rgZ * fwY
    upY = rgZ * fwX - rgX * fwZ
    upZ = rgX * fwY - rgY * fwX
    focal = (VPH / 2) / TAN(25 * PI / 180)
END SUB

SUB Line3D (ax AS SINGLE, ay AS SINGLE, az AS SINGLE, bx AS SINGLE, by AS SINGLE, bz AS SINGLE, c AS _UNSIGNED LONG)
    DIM AS SINGLE x1, y1, z1, x2, y2, z2, t
    x1 = (ax - eyeX) * rgX + (ay - eyeY) * rgY + (az - eyeZ) * rgZ
    y1 = (ax - eyeX) * upX + (ay - eyeY) * upY + (az - eyeZ) * upZ
    z1 = (ax - eyeX) * fwX + (ay - eyeY) * fwY + (az - eyeZ) * fwZ
    x2 = (bx - eyeX) * rgX + (by - eyeY) * rgY + (bz - eyeZ) * rgZ
    y2 = (bx - eyeX) * upX + (by - eyeY) * upY + (bz - eyeZ) * upZ
    z2 = (bx - eyeX) * fwX + (by - eyeY) * fwY + (bz - eyeZ) * fwZ
    IF z1 < NEARZ AND z2 < NEARZ THEN EXIT SUB
    IF z1 < NEARZ THEN
        t = (NEARZ - z1) / (z2 - z1)
        x1 = x1 + (x2 - x1) * t: y1 = y1 + (y2 - y1) * t: z1 = NEARZ
    END IF
    IF z2 < NEARZ THEN
        t = (NEARZ - z2) / (z1 - z2)
        x2 = x2 + (x1 - x2) * t: y2 = y2 + (y1 - y2) * t: z2 = NEARZ
    END IF
    LINE (VPW / 2 + x1 * focal / z1, VPH / 2 - y1 * focal / z1)-(VPW / 2 + x2 * focal / z2, VPH / 2 - y2 * focal / z2), c
END SUB

SUB DrawGrid
    DIM i AS LONG
    DIM AS _UNSIGNED LONG c1, c2
    FOR i = -10 TO 10
        IF i = 0 THEN c1 = _RGB32(80, 120, 230): c2 = _RGB32(220, 80, 80) ELSE c1 = _RGB32(78, 86, 104): c2 = c1
        Line3D i, 0, -10, i, 0, 10, c1
        Line3D -10, 0, i, 10, 0, i, c2
    NEXT
END SUB

SUB FillTri (x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE, x3 AS SINGLE, y3 AS SINGLE, c AS _UNSIGNED LONG)
    DIM AS SINGLE ax, ay, bx, by, cx, cy, yc, xa, xb
    DIM AS LONG y, ys, ye, xs, xe
    ax = x1: ay = y1: bx = x2: by = y2: cx = x3: cy = y3
    IF by < ay THEN SWAP ax, bx: SWAP ay, by
    IF cy < ay THEN SWAP ax, cx: SWAP ay, cy
    IF cy < by THEN SWAP bx, cx: SWAP by, cy
    IF cy - ay < 0.001 THEN EXIT SUB
    ys = _CEIL(ay - 0.5): ye = _CEIL(cy - 0.5) - 1
    IF ys < 0 THEN ys = 0
    IF ye > VPH - 1 THEN ye = VPH - 1
    FOR y = ys TO ye
        yc = y + 0.5
        xa = ax + (cx - ax) * (yc - ay) / (cy - ay)
        IF yc < by THEN
            xb = ax + (bx - ax) * (yc - ay) / (by - ay)
        ELSE
            xb = bx + (cx - bx) * (yc - by) / (cy - by)
        END IF
        IF xa > xb THEN SWAP xa, xb
        xs = _CEIL(xa - 0.5): xe = _CEIL(xb - 0.5) - 1
        IF xs < 0 THEN xs = 0
        IF xe > VPW - 1 THEN xe = VPW - 1
        IF xs <= xe THEN LINE (xs, y)-(xe, y), c
    NEXT
END SUB

SUB AddObjectTris (o AS LONG)
    DIM AS LONG m, i, f, a, b, c, vs, ve, visible
    DIM AS SINGLE cxr, sxr, cyr, syr, czr, szr, x, y, z, t, dx, dy, dz
    DIM AS SINGLE ux, uy, uz, vx, vy, vz, nx, ny, nz, l, ndl, ndv, shade, tx, ty, tz
    DIM AS LONG r, g, bb
    DIM fcol AS _UNSIGNED LONG
    m = objMesh(o)
    IF m < 1 THEN EXIT SUB
    vs = meshVS(m): ve = vs + meshVC(m) - 1
    cxr = COS(ov(o, 3) * PI / 180): sxr = SIN(ov(o, 3) * PI / 180)
    cyr = COS(ov(o, 4) * PI / 180): syr = SIN(ov(o, 4) * PI / 180)
    czr = COS(ov(o, 5) * PI / 180): szr = SIN(ov(o, 5) * PI / 180)
    FOR i = vs TO ve
        x = MV(i, 0) * ov(o, 6): y = MV(i, 1) * ov(o, 7): z = MV(i, 2) * ov(o, 8)
        t = y * cxr - z * sxr: z = y * sxr + z * cxr: y = t
        t = x * cyr + z * syr: z = -x * syr + z * cyr: x = t
        t = x * czr - y * szr: y = x * szr + y * czr: x = t
        x = x + ov(o, 0): y = y + ov(o, 1): z = z + ov(o, 2)
        wx(i) = x: wy(i) = y: wz(i) = z
        dx = x - eyeX: dy = y - eyeY: dz = z - eyeZ
        ez(i) = dx * fwX + dy * fwY + dz * fwZ
        IF ez(i) > NEARZ THEN
            sx(i) = VPW / 2 + (dx * rgX + dy * rgY + dz * rgZ) * focal / ez(i)
            sy(i) = VPH / 2 - (dx * upX + dy * upY + dz * upZ) * focal / ez(i)
        END IF
    NEXT
    FOR f = meshFS(m) TO meshFS(m) + meshFC(m) - 1
        a = MF(f, 0): b = MF(f, 1): c = MF(f, 2)
        IF ez(a) > NEARZ AND ez(b) > NEARZ AND ez(c) > NEARZ THEN
            ux = wx(b) - wx(a): uy = wy(b) - wy(a): uz = wz(b) - wz(a)
            vx = wx(c) - wx(a): vy = wy(c) - wy(a): vz = wz(c) - wz(a)
            nx = uy * vz - uz * vy: ny = uz * vx - ux * vz: nz = ux * vy - uy * vx
            l = SQR(nx * nx + ny * ny + nz * nz)
            IF l > 1E-12 THEN
                nx = nx / l: ny = ny / l: nz = nz / l
                tx = eyeX - wx(a): ty = eyeY - wy(a): tz = eyeZ - wz(a)
                l = SQR(tx * tx + ty * ty + tz * tz)
                IF l < 0.00001 THEN l = 0.00001
                ndv = (nx * tx + ny * ty + nz * tz) / l
                visible = -1
                IF ndv < 0 THEN
                    IF cullOn THEN
                        visible = 0
                    ELSE
                        nx = -nx: ny = -ny: nz = -nz: ndv = -ndv
                    END IF
                END IF
                IF visible AND triCount < MAXT THEN
                    ndl = nx * LX + ny * LY + nz * LZ
                    IF ndl < 0 THEN ndl = 0
                    shade = 0.24 + 0.6 * ndl + 0.22 * ndv
                    fcol = MFC(f): IF fcol = 0 THEN fcol = objCol(o)
                    r = _RED32(fcol) * shade: IF r > 255 THEN r = 255
                    g = _GREEN32(fcol) * shade: IF g > 255 THEN g = 255
                    bb = _BLUE32(fcol) * shade: IF bb > 255 THEN bb = 255
                    triCount = triCount + 1
                    tD(triCount) = (ez(a) + ez(b) + ez(c)) / 3
                    tP(triCount, 0) = sx(a): tP(triCount, 1) = sy(a)
                    tP(triCount, 2) = sx(b): tP(triCount, 3) = sy(b)
                    tP(triCount, 4) = sx(c): tP(triCount, 5) = sy(c)
                    tC(triCount) = _RGB32(r, g, bb)
                    tObj(triCount) = o
                END IF
            END IF
        END IF
    NEXT
END SUB

SUB QSortTris (lo AS LONG, hi AS LONG)
    DIM AS LONG i, j
    DIM pv AS SINGLE
    i = lo: j = hi
    pv = tD(tOrd((lo + hi) \ 2))
    DO WHILE i <= j
        DO WHILE tD(tOrd(i)) > pv: i = i + 1: LOOP
        DO WHILE tD(tOrd(j)) < pv: j = j - 1: LOOP
        IF i <= j THEN
            SWAP tOrd(i), tOrd(j)
            i = i + 1: j = j - 1
        END IF
    LOOP
    IF lo < j THEN QSortTris lo, j
    IF i < hi THEN QSortTris i, hi
END SUB

' Draws the scene into vpImg. showUI adds the selection outline.
SUB RenderScene (showUI AS LONG)
    DIM AS LONG o, k, i
    _DEST vpImg
    _PUTIMAGE (0, 0), bgImg, vpImg
    SetupCamera
    IF gridOn THEN DrawGrid
    triCount = 0
    FOR o = 1 TO objCount
        AddObjectTris o
    NEXT
    FOR k = 1 TO triCount
        tOrd(k) = k
    NEXT
    IF triCount > 1 THEN QSortTris 1, triCount
    FOR k = 1 TO triCount
        i = tOrd(k)
        FillTri tP(i, 0), tP(i, 1), tP(i, 2), tP(i, 3), tP(i, 4), tP(i, 5), tC(i)
    NEXT
    IF showUI AND sel > 0 THEN
        FOR k = 1 TO triCount
            i = tOrd(k)
            IF tObj(i) = sel THEN
                LINE (tP(i, 0), tP(i, 1))-(tP(i, 2), tP(i, 3)), _RGBA32(255, 225, 60, 90)
                LINE (tP(i, 2), tP(i, 3))-(tP(i, 4), tP(i, 5)), _RGBA32(255, 225, 60, 90)
                LINE (tP(i, 4), tP(i, 5))-(tP(i, 0), tP(i, 1)), _RGBA32(255, 225, 60, 90)
            END IF
        NEXT
    END IF
    _DEST 0
END SUB

FUNCTION PointInTri& (px AS SINGLE, py AS SINGLE, ax AS SINGLE, ay AS SINGLE, bx AS SINGLE, by AS SINGLE, cx AS SINGLE, cy AS SINGLE)
    DIM AS SINGLE d1, d2, d3
    DIM AS LONG hn, hp
    d1 = (px - bx) * (ay - by) - (ax - bx) * (py - by)
    d2 = (px - cx) * (by - cy) - (bx - cx) * (py - cy)
    d3 = (px - ax) * (cy - ay) - (cx - ax) * (py - ay)
    hn = (d1 < 0) OR (d2 < 0) OR (d3 < 0)
    hp = (d1 > 0) OR (d2 > 0) OR (d3 > 0)
    PointInTri& = NOT (hn AND hp)
END FUNCTION

' Returns the object under a viewport pixel, using the last render.
FUNCTION PickObject& (px AS SINGLE, py AS SINGLE)
    DIM AS LONG k, i
    PickObject& = 0
    FOR k = triCount TO 1 STEP -1
        i = tOrd(k)
        IF PointInTri&(px, py, tP(i, 0), tP(i, 1), tP(i, 2), tP(i, 3), tP(i, 4), tP(i, 5)) THEN
            PickObject& = tObj(i): EXIT FUNCTION
        END IF
    NEXT
END FUNCTION

'==================================================================
' Input
'==================================================================
FUNCTION InRect& (x AS LONG, y AS LONG, rx AS LONG, ry AS LONG, rw AS LONG, rh AS LONG)
    InRect& = (x >= rx AND x < rx + rw AND y >= ry AND y < ry + rh)
END FUNCTION

FUNCTION InViewport&
    InViewport& = InRect&(mx, my, VPX, VPY, VPW, VPH)
END FUNCTION

FUNCTION ShiftDown&
    ShiftDown& = _KEYDOWN(100304) OR _KEYDOWN(100303)
END FUNCTION

FUNCTION CtrlDown&
    CtrlDown& = _KEYDOWN(100306) OR _KEYDOWN(100305)
END FUNCTION

FUNCTION PropY& (p AS LONG)
    PropY& = PROPTOP + p * 22 + (p \ 3) * 8
END FUNCTION

FUNCTION PropName$ (p AS LONG)
    SELECT CASE p
        CASE 0: PropName$ = "Pos X"
        CASE 1: PropName$ = "Pos Y"
        CASE 2: PropName$ = "Pos Z"
        CASE 3: PropName$ = "Turn X"
        CASE 4: PropName$ = "Turn Y"
        CASE 5: PropName$ = "Turn Z"
        CASE 6: PropName$ = "Size X"
        CASE 7: PropName$ = "Size Y"
        CASE 8: PropName$ = "Size Z"
    END SELECT
END FUNCTION

FUNCTION PropStep! (p AS LONG)
    IF p < 3 THEN
        PropStep! = 0.1
    ELSEIF p < 6 THEN
        PropStep! = 5
    ELSE
        PropStep! = 0.1
    END IF
END FUNCTION

FUNCTION PropDrag! (p AS LONG)
    IF p < 3 THEN
        PropDrag! = 0.02
    ELSEIF p < 6 THEN
        PropDrag! = 1
    ELSE
        PropDrag! = 0.01
    END IF
END FUNCTION

SUB HandleKeys
    DIM k AS LONG
    k = _KEYHIT
    DO WHILE k <> 0
        IF modelMode AND k <> 9 THEN k = 0
        SELECT CASE k
            CASE 32: TogglePlay
            CASE 19200: GoFrame curFrame - 1
            CASE 19712: GoFrame curFrame + 1
            CASE 18176: GoFrame 0
            CASE 20224: GoFrame endFrame
            CASE 75, 107: DoButton "setkey"
            CASE 9: IF objCount > 0 THEN sel = (sel MOD objCount) + 1
        END SELECT
        k = _KEYHIT
    LOOP
END SUB

SUB HandleMouse
    DIM AS LONG wheel, b1, b2, dx, dy
    DIM wpp AS SINGLE
    wheel = 0
    DO WHILE _MOUSEINPUT
        wheel = wheel + _MOUSEWHEEL
    LOOP
    mx = _MOUSEX: my = _MOUSEY
    b1 = _MOUSEBUTTON(1): b2 = _MOUSEBUTTON(2)
    dx = mx - lastMX: dy = my - lastMY

    IF wheel <> 0 AND InRect&(mx, my, PANX, LISTY, SCRW - PANX, LISTROWS * ROWH) THEN
        listTop = listTop + wheel
        IF listTop > objCount - LISTROWS THEN listTop = objCount - LISTROWS
        IF listTop < 0 THEN listTop = 0
    END IF
    IF wheel <> 0 AND InViewport& THEN
        camDist = camDist * 1.12 ^ wheel
        IF camDist < 1 THEN camDist = 1
        IF camDist > 200 THEN camDist = 200
    END IF

    ' right button: orbit, or pan with Shift
    IF b2 AND NOT pb2 THEN
        IF InViewport& THEN rDrag = -1
    END IF
    IF b2 = 0 THEN rDrag = 0
    IF rDrag AND (dx <> 0 OR dy <> 0) THEN
        IF ShiftDown& THEN
            SetupCamera
            wpp = camDist / focal
            camTX = camTX - rgX * dx * wpp + upX * dy * wpp
            camTY = camTY - rgY * dx * wpp + upY * dy * wpp
            camTZ = camTZ - rgZ * dx * wpp + upZ * dy * wpp
        ELSE
            camYaw = camYaw - dx * 0.4
            camPitch = camPitch + dy * 0.4
            IF camPitch > 85 THEN camPitch = 85
            IF camPitch < -85 THEN camPitch = -85
        END IF
    END IF

    IF b1 AND NOT pb1 THEN LeftPress
    IF b1 AND pb1 THEN LeftDrag dx, dy
    IF b1 = 0 AND pb1 <> 0 THEN LeftRelease

    pb1 = b1: pb2 = b2: lastMX = mx: lastMY = my
END SUB

SUB LeftPress
    DIM AS LONG i, p, y
    pressT = "": pressIdx = 0: pressX = mx: pressY = my: dragMoved = 0
    FOR i = 1 TO btnCount
        IF BtnOn&(i) AND InRect&(mx, my, bX(i), bY(i), bW(i), bH(i)) THEN
            pressT = "btn": pressIdx = i: EXIT SUB
        END IF
    NEXT
    IF InViewport& THEN
        sel = PickObject&(mx - VPX + 0.5, my - VPY + 0.5)
        IF sel > 0 THEN pressT = "move"
        EXIT SUB
    END IF
    IF InRect&(mx, my, TRKX - 6, TRKY, TRKW + 12, TRKH) AND NOT modelMode THEN
        pressT = "scrub": ScrubTo mx
        EXIT SUB
    END IF
    FOR i = 0 TO LISTROWS - 1
        IF listTop + i + 1 <= objCount THEN
            IF InRect&(mx, my, PANX + 4, LISTY + i * ROWH, 284, ROWH - 1) THEN sel = listTop + i + 1: EXIT SUB
        END IF
    NEXT
    IF sel > 0 THEN
        IF InRect&(mx, my, PANX + 74, NAMEY, 172, 18) THEN pressT = "name": EXIT SUB
        IF InRect&(mx, my, PANX + 74, COLY, 40, 18) AND NOT IsModel&(sel) THEN pressT = "colour": EXIT SUB
        FOR p = 0 TO 8
            y = PropY&(p)
            IF InRect&(mx, my, PANX + 74, y, 20, 18) THEN pressT = "minus": pressIdx = p: EXIT SUB
            IF InRect&(mx, my, PANX + 98, y, 124, 18) THEN pressT = "value": pressIdx = p: EXIT SUB
            IF InRect&(mx, my, PANX + 226, y, 20, 18) THEN pressT = "plus": pressIdx = p: EXIT SUB
        NEXT
    END IF
END SUB

SUB LeftDrag (dx AS LONG, dy AS LONG)
    DIM mult AS SINGLE
    IF ABS(mx - pressX) + ABS(my - pressY) > 2 THEN dragMoved = -1
    SELECT CASE pressT
        CASE "move"
            IF dragMoved AND sel > 0 AND (dx <> 0 OR dy <> 0) THEN MoveSelected dx, dy
        CASE "scrub"
            ScrubTo mx
        CASE "value"
            IF dragMoved AND dx <> 0 AND sel > 0 THEN
                mult = 1: IF ShiftDown& THEN mult = 0.1
                ChangeValue sel, pressIdx, ov(sel, pressIdx) + dx * PropDrag!(pressIdx) * mult
            END IF
    END SELECT
END SUB

SUB LeftRelease
    DIM AS STRING s
    DIM c AS _UNSIGNED LONG
    DIM y AS LONG
    SELECT CASE pressT
        CASE "btn"
            IF InRect&(mx, my, bX(pressIdx), bY(pressIdx), bW(pressIdx), bH(pressIdx)) THEN DoButton bId(pressIdx)
        CASE "name"
            IF sel > 0 THEN
                s = _INPUTBOX$("Rename", "Name for this object:", objName(sel))
                s = _TRIM$(s)
                IF LEN(s) THEN objName(sel) = LEFT$(s, 24): dirty = -1: modelDirty = -1
            END IF
        CASE "colour"
            IF sel > 0 THEN
                c = _COLORCHOOSERDIALOG("Object colour", objCol(sel))
                IF c <> 0 THEN objCol(sel) = c OR &HFF000000~&: dirty = -1: modelDirty = -1
            END IF
        CASE "minus", "plus"
            y = PropY&(pressIdx)
            IF sel > 0 THEN
                IF pressT = "minus" THEN
                    IF InRect&(mx, my, PANX + 74, y, 20, 18) THEN ChangeValue sel, pressIdx, ov(sel, pressIdx) - PropStep!(pressIdx)
                ELSE
                    IF InRect&(mx, my, PANX + 226, y, 20, 18) THEN ChangeValue sel, pressIdx, ov(sel, pressIdx) + PropStep!(pressIdx)
                END IF
            END IF
        CASE "value"
            IF NOT dragMoved AND sel > 0 THEN
                s = _INPUTBOX$("PolyMotion", "New value for " + PropName$(pressIdx) + ":", Fmt$(ov(sel, pressIdx)))
                s = _TRIM$(s)
                IF LEN(s) THEN ChangeValue sel, pressIdx, VAL(s)
            END IF
    END SELECT
    pressT = ""
END SUB

SUB ScrubTo (x AS LONG)
    DIM f AS LONG
    f = INT((x - TRKX) / TRKW * endFrame + 0.5)
    IF f <> curFrame OR playing THEN
        playing = 0
        GoFrame f
    END IF
END SUB

SUB MoveSelected (dx AS LONG, dy AS LONG)
    DIM AS SINGLE d, wpp, fx, fz, l
    SetupCamera
    d = (ov(sel, 0) - eyeX) * fwX + (ov(sel, 1) - eyeY) * fwY + (ov(sel, 2) - eyeZ) * fwZ
    IF d < 0.5 THEN d = 0.5
    wpp = d / focal
    IF CtrlDown& THEN
        ov(sel, 1) = ov(sel, 1) - dy * wpp
    ELSE
        fx = fwX: fz = fwZ
        l = SQR(fx * fx + fz * fz)
        IF l < 0.0001 THEN l = 0.0001
        fx = fx / l: fz = fz / l
        ov(sel, 0) = ov(sel, 0) + (dx * rgX - dy * fx) * wpp
        ov(sel, 2) = ov(sel, 2) + (dx * rgZ - dy * fz) * wpp
    END IF
    AfterEdit sel
END SUB

FUNCTION ConfirmDiscard&
    IF dirty = 0 THEN ConfirmDiscard& = -1: EXIT FUNCTION
    IF _MESSAGEBOX("PolyMotion", "You have unsaved changes. Discard them?", "yesno", "warning", 0) = 1 THEN
        ConfirmDiscard& = -1
    ELSE
        ConfirmDiscard& = 0
    END IF
END FUNCTION

SUB DoButton (id AS STRING)
    DIM s AS STRING
    DIM n AS LONG
    SELECT CASE id
        CASE "new"
            IF ConfirmDiscard& THEN ResetScene: Status "New scene."
        CASE "open"
            IF ConfirmDiscard& THEN
                s = _OPENFILEDIALOG$("Open scene", "", "*.pmo|*.PMO", "PolyMotion scenes")
                IF s <> "" THEN LoadScene s
            END IF
        CASE "save"
            s = sceneFile
            IF s = "" OR ShiftDown& THEN
                s = _SAVEFILEDIALOG$("Save scene", "scene.pmo", "*.pmo|*.PMO", "PolyMotion scenes")
            END IF
            IF s <> "" THEN
                IF LCASE$(RIGHT$(s, 4)) <> ".pmo" THEN s = s + ".pmo"
                SaveScene s
            END IF
        CASE "cube", "sphere", "cylinder", "cone", "torus", "pyramid", "wedge"
            AddShape id
        CASE "maker": EnterModelMaker
        CASE "mdone": LeaveModelMaker -1
        CASE "mcancel": LeaveModelMaker 0
        CASE "dup": DuplicatePart
        CASE "mrename"
            s = _INPUTBOX$("Rename model", "Name for this model:", modelName)
            IF _TRIM$(s) <> "" THEN modelName = LEFT$(_TRIM$(s), 24): modelDirty = -1
        CASE "msave"
            IF objCount = 0 THEN
                Status "Add some shapes first."
            ELSE
                s = _SAVEFILEDIALOG$("Save model", modelName + ".obj", "*.obj|*.OBJ", "Wavefront OBJ models")
                IF s <> "" THEN
                    IF LCASE$(RIGHT$(s, 4)) <> ".obj" THEN s = s + ".obj"
                    SaveModelObj s, BuildRecipe$, modelName
                    modelName = StemOf$(s)
                END IF
            END IF
        CASE "mopen"
            s = _OPENFILEDIALOG$("Open model", "", "*.obj|*.OBJ", "Wavefront OBJ models")
            IF s <> "" THEN
                IF ObjRecipe$(s) = "" THEN
                    _MESSAGEBOX "PolyMotion", "That .obj wasn't made by the Model Maker, so it can't be taken apart into shapes. You can still add it to a scene with Load OBJ.", "info"
                ELSE
                    n = -1
                    IF modelDirty AND objCount > 0 THEN n = (_MESSAGEBOX("PolyMotion", "Replace the model you're building?", "yesno", "question", 0) = 1)
                    IF n THEN
                        LoadRecipeParts ObjRecipe$(s)
                        modelName = StemOf$(s): modelDirty = 0
                        Status "Opened " + modelName + "."
                    END IF
                END IF
            END IF
        CASE "obj": AddOBJ
        CASE "delete": DeleteSelected
        CASE "export": ExportFrames
        CASE "first": playing = 0: GoFrame 0
        CASE "prev": playing = 0: GoFrame curFrame - 1
        CASE "play": TogglePlay
        CASE "next": playing = 0: GoFrame curFrame + 1
        CASE "last": playing = 0: GoFrame endFrame
        CASE "setkey"
            IF sel = 0 THEN
                Status "Select an object first."
            ELSE
                SetKey sel, curFrame
                Status "Keyframe set for " + objName(sel) + " at frame" + STR$(curFrame) + "."
            END IF
        CASE "delkey"
            IF sel = 0 THEN Status "Select an object first." ELSE DelKey sel, curFrame
        CASE "auto": autoKey = NOT autoKey
        CASE "ease": easeOn = NOT easeOn: UpdateFrame
        CASE "loop": loopOn = NOT loopOn
        CASE "grid": gridOn = NOT gridOn
        CASE "cull": cullOn = NOT cullOn
        CASE "lock": lockScale = NOT lockScale
        CASE "length"
            s = _INPUTBOX$("Animation length", "Last frame number (10 - 9999):", LTRIM$(STR$(endFrame)))
            IF _TRIM$(s) <> "" THEN
                n = VAL(s)
                IF n < 10 THEN n = 10
                IF n > 9999 THEN n = 9999
                endFrame = n: dirty = -1
                GoFrame curFrame
            END IF
        CASE "fps"
            s = _INPUTBOX$("Playback speed", "Frames per second (1 - 60):", LTRIM$(STR$(fpsRate)))
            IF _TRIM$(s) <> "" THEN
                n = VAL(s)
                IF n < 1 THEN n = 1
                IF n > 60 THEN n = 60
                fpsRate = n: dirty = -1
            END IF
    END SELECT
END SUB

'==================================================================
' Drawing the interface
'==================================================================
SUB Status (msg AS STRING)
    statusMsg = msg
    statusTime = TIMER(.001)
END SUB

SUB Txt (x AS LONG, y AS LONG, s AS STRING, c AS _UNSIGNED LONG)
    COLOR c
    _PRINTSTRING (x, y), s
END SUB

FUNCTION Fmt$ (v AS SINGLE)
    DIM s AS STRING
    DIM r AS SINGLE
    r = INT(v * 100 + 0.5) / 100
    s = LTRIM$(STR$(r))
    IF LEFT$(s, 1) = "." THEN s = "0" + s
    IF LEFT$(s, 2) = "-." THEN s = "-0" + MID$(s, 2)
    IF s = "-0" THEN s = "0"
    Fmt$ = s
END FUNCTION

FUNCTION BtnActive& (id AS STRING)
    SELECT CASE id
        CASE "play": BtnActive& = playing
        CASE "auto": BtnActive& = autoKey
        CASE "ease": BtnActive& = easeOn
        CASE "loop": BtnActive& = loopOn
        CASE "grid": BtnActive& = gridOn
        CASE "cull": BtnActive& = cullOn
        CASE "lock": BtnActive& = lockScale
        CASE ELSE: BtnActive& = 0
    END SELECT
END FUNCTION

SUB DrawButtons
    DIM AS LONG i, hov
    DIM AS STRING lab
    DIM AS _UNSIGNED LONG fc
    FOR i = 1 TO btnCount
        IF NOT BtnOn&(i) THEN _CONTINUE
        lab = bLabel(i)
        IF bId(i) = "play" AND playing THEN lab = "Pause"
        IF bId(i) = "lock" THEN
            IF lockScale THEN lab = "Same size all ways" ELSE lab = "Separate X/Y/Z"
        END IF
        hov = InRect&(mx, my, bX(i), bY(i), bW(i), bH(i))
        IF BtnActive&(bId(i)) THEN
            IF hov THEN fc = _RGB32(80, 130, 205) ELSE fc = _RGB32(62, 108, 180)
        ELSE
            IF hov THEN fc = _RGB32(86, 92, 106) ELSE fc = _RGB32(66, 71, 84)
        END IF
        LINE (bX(i), bY(i))-(bX(i) + bW(i) - 1, bY(i) + bH(i) - 1), fc, BF
        LINE (bX(i), bY(i))-(bX(i) + bW(i) - 1, bY(i) + bH(i) - 1), _RGB32(110, 116, 132), B
        Txt bX(i) + (bW(i) - LEN(lab) * 8) \ 2, bY(i) + (bH(i) - 16) \ 2, lab, _RGB32(235, 238, 245)
    NEXT
END SUB

SUB DrawPanel
    DIM AS LONG i, y, p
    DIM AS STRING s
    DIM AS _UNSIGNED LONG white, dim1, boxc
    white = _RGB32(230, 233, 240): dim1 = _RGB32(150, 156, 170): boxc = _RGB32(44, 47, 56)
    LINE (PANX - 2, VPY)-(SCRW - 1, TLY - 3), _RGB32(40, 43, 51), BF
    IF modelMode THEN s = "Parts (" ELSE s = "Objects ("
    s = s + LTRIM$(STR$(objCount)) + "/" + LTRIM$(STR$(MAXOBJ)) + ")"
    IF objCount > LISTROWS THEN s = s + "  - scroll for more"
    Txt PANX + 8, VPY + 4, s, dim1
    IF objCount = 0 THEN Txt PANX + 8, LISTY + 4, "Add a shape from the toolbar.", dim1
    IF sel > 0 THEN
        IF sel <= listTop THEN listTop = sel - 1
        IF sel > listTop + LISTROWS THEN listTop = sel - LISTROWS
    END IF
    IF listTop > objCount - LISTROWS THEN listTop = objCount - LISTROWS
    IF listTop < 0 THEN listTop = 0
    FOR i = listTop + 1 TO objCount
        IF i > listTop + LISTROWS THEN EXIT FOR
        y = LISTY + (i - 1 - listTop) * ROWH
        IF i = sel THEN LINE (PANX + 4, y)-(PANX + 287, y + ROWH - 2), _RGB32(62, 108, 180), BF
        LINE (PANX + 8, y + 3)-(PANX + 19, y + 13), objCol(i), BF
        Txt PANX + 26, y + 1, objName(i), white
        IF keyCount(i) > 0 THEN
            s = LTRIM$(STR$(keyCount(i))) + " key": IF keyCount(i) > 1 THEN s = s + "s"
            Txt PANX + 284 - LEN(s) * 8, y + 1, s, dim1
        END IF
    NEXT
    LINE (PANX + 4, NAMEY - 8)-(SCRW - 8, NAMEY - 8), _RGB32(70, 74, 86)
    IF sel = 0 THEN
        Txt PANX + 8, NAMEY + 4, "Click an object to select it.", dim1
        EXIT SUB
    END IF
    Txt PANX + 8, NAMEY + 1, "Name", dim1
    LINE (PANX + 74, NAMEY)-(PANX + 245, NAMEY + 17), boxc, BF
    Txt PANX + 78, NAMEY + 1, LEFT$(objName(sel), 21), white
    Txt PANX + 8, COLY + 1, "Colour", dim1
    IF IsModel&(sel) THEN
        Txt PANX + 74, COLY + 1, "set in the Model Maker", dim1
    ELSE
        LINE (PANX + 74, COLY)-(PANX + 113, COLY + 17), objCol(sel), BF
        LINE (PANX + 74, COLY)-(PANX + 113, COLY + 17), _RGB32(200, 200, 200), B
    END IF
    IF HasKeyAt&(sel, curFrame) AND NOT modelMode THEN
        Txt PANX + 124, COLY + 1, "Key on this frame", _RGB32(250, 210, 70)
    END IF
    FOR p = 0 TO 8
        y = PropY&(p)
        Txt PANX + 8, y + 1, PropName$(p), dim1
        LINE (PANX + 74, y)-(PANX + 93, y + 17), _RGB32(66, 71, 84), BF
        Txt PANX + 80, y + 1, "-", white
        LINE (PANX + 98, y)-(PANX + 221, y + 17), boxc, BF
        s = Fmt$(ov(sel, p))
        Txt PANX + 98 + (124 - LEN(s) * 8) \ 2, y + 1, s, white
        LINE (PANX + 226, y)-(PANX + 245, y + 17), _RGB32(66, 71, 84), BF
        Txt PANX + 232, y + 1, "+", white
    NEXT
END SUB

SUB Diamond (x AS LONG, y AS LONG, r AS LONG, c AS _UNSIGNED LONG)
    DIM d AS LONG
    FOR d = -r TO r
        LINE (x - (r - ABS(d)), y + d)-(x + (r - ABS(d)), y + d), c
    NEXT
END SUB

FUNCTION FrameX& (f AS LONG)
    FrameX& = TRKX + f * TRKW / endFrame
END FUNCTION

SUB DrawTimeline
    DIM AS LONG f, x, minor, major, o, k, i
    DIM ppf AS SINGLE
    IF modelMode THEN
        Txt 330, TLY + 10, "Building: " + modelName, _RGB32(150, 230, 160)
        i = TLY + 44
        Txt 20, i, "Add shapes from the toolbar, then move, turn, size and colour each one. Tip: turn off 'Same size all ways'", _RGB32(140, 146, 160)
        Txt 20, i + 20, "to stretch shapes into planks, posts and walls. Duplicate copies the selected part.", _RGB32(140, 146, 160)
        Txt 20, i + 40, "Done puts the model in your scene as one object. Save Model writes an .obj (+ .mtl colours) you can reuse.", _RGB32(140, 146, 160)
        Txt 20, i + 60, "View: left-drag moves the selected part (Ctrl = up/down), right-drag orbits, Shift+right-drag pans, wheel zooms.", _RGB32(140, 146, 160)
        EXIT SUB
    END IF
    Txt 878, TLY + 10, "Frame " + LTRIM$(STR$(curFrame)) + " / " + LTRIM$(STR$(endFrame)) + "   " + LTRIM$(STR$(fpsRate)) + " fps", _RGB32(230, 233, 240)
    LINE (TRKX, TRKY)-(TRKX + TRKW, TRKY + TRKH), _RGB32(30, 32, 38), BF
    ppf = TRKW / endFrame
    minor = 1
    IF ppf < 4 THEN minor = 5
    IF ppf < 0.8 THEN minor = 25
    IF ppf < 0.16 THEN minor = 100
    major = 5
    DO WHILE major * ppf < 46
        SELECT CASE major
            CASE 5: major = 10
            CASE 10: major = 20
            CASE 20: major = 50
            CASE 50: major = 100
            CASE 100: major = 200
            CASE 200: major = 500
            CASE ELSE: major = major * 2
        END SELECT
    LOOP
    FOR f = 0 TO endFrame STEP minor
        x = FrameX&(f)
        LINE (x, TRKY + TRKH - 5)-(x, TRKY + TRKH), _RGB32(80, 85, 98)
    NEXT
    FOR f = 0 TO endFrame STEP major
        x = FrameX&(f)
        LINE (x, TRKY + 16)-(x, TRKY + TRKH), _RGB32(100, 106, 120)
        IF x + 2 + LEN(LTRIM$(STR$(f))) * 8 < TRKX + TRKW THEN Txt x + 2, TRKY, LTRIM$(STR$(f)), _RGB32(140, 146, 160)
    NEXT
    ' keys of other objects (small) and the selected one (diamonds)
    FOR o = 1 TO objCount
        IF o <> sel THEN
            FOR k = 1 TO keyCount(o)
                x = FrameX&(keyFr(o, k))
                LINE (x - 1, TRKY + TRKH - 9)-(x + 1, TRKY + TRKH - 6), _RGB32(130, 136, 150), BF
            NEXT
        END IF
    NEXT
    IF sel > 0 THEN
        FOR k = 1 TO keyCount(sel)
            x = FrameX&(keyFr(sel, k))
            Diamond x, TRKY + 24, 6, _RGB32(250, 210, 70)
            Diamond x, TRKY + 24, 3, _RGB32(150, 110, 20)
        NEXT
    END IF
    x = FrameX&(curFrame)
    LINE (x, TRKY - 2)-(x, TRKY + TRKH + 2), _RGB32(240, 80, 80)
    LINE (x - 1, TRKY - 2)-(x + 1, TRKY + TRKH + 2), _RGB32(240, 80, 80), BF
    i = SCRH - 46
    Txt 20, i, "View: left-click selects, left-drag moves (Ctrl = up/down), right-drag orbits (Shift = pan), wheel zooms.", _RGB32(140, 146, 160)
    Txt 20, i + 20, "Keys: Space play/pause, Left/Right step, Home/End, K set key, Tab next object.  Values: drag or click to type.", _RGB32(140, 146, 160)
END SUB

SUB DrawAll
    DIM s AS STRING
    _DEST 0
    CLS , _RGB32(34, 36, 43)
    RenderScene -1
    _PUTIMAGE (VPX, VPY), vpImg, 0
    IF modelMode THEN
        LINE (VPX, VPY)-(VPX + VPW - 1, VPY + VPH - 1), _RGB32(90, 200, 120), B
        LINE (VPX + 1, VPY + 1)-(VPX + VPW - 2, VPY + VPH - 2), _RGB32(90, 200, 120), B
        Txt VPX + 8, VPY + 6, "MODEL MAKER - " + modelName, _RGB32(150, 230, 160)
    ELSE
        IF autoKey THEN
            LINE (VPX, VPY)-(VPX + VPW - 1, VPY + VPH - 1), _RGB32(215, 70, 70), B
            LINE (VPX + 1, VPY + 1)-(VPX + VPW - 2, VPY + VPH - 2), _RGB32(215, 70, 70), B
            Txt VPX + VPW - 84, VPY + 6, "Auto Key", _RGB32(240, 110, 110)
        END IF
        Txt VPX + 8, VPY + 6, "Frame" + STR$(curFrame), _RGB32(220, 224, 232)
    END IF
    IF TIMER(.001) - statusTime < 5 AND TIMER(.001) >= statusTime AND statusMsg <> "" THEN
        LINE (VPX + 4, VPY + VPH - 26)-(VPX + 12 + LEN(statusMsg) * 8, VPY + VPH - 6), _RGBA32(0, 0, 0, 150), BF
        Txt VPX + 8, VPY + VPH - 24, statusMsg, _RGB32(240, 240, 200)
    END IF
    LINE (0, 0)-(SCRW - 1, VPY - 2), _RGB32(48, 51, 60), BF
    LINE (0, TLY - 2)-(SCRW - 1, SCRH - 1), _RGB32(40, 43, 51), BF
    DrawPanel
    DrawButtons
    DrawTimeline
    s = ""
END SUB

SUB ShowProgress (msg AS STRING, frac AS SINGLE)
    DIM w AS LONG
    _DEST 0
    LINE (300, 300)-(800, 380), _RGB32(30, 32, 40), BF
    LINE (300, 300)-(800, 380), _RGB32(120, 126, 140), B
    Txt 316, 312, msg, _RGB32(235, 238, 245)
    IF frac >= 0 THEN
        w = 468 * frac
        LINE (316, 344)-(784, 364), _RGB32(50, 54, 64), BF
        IF w > 0 THEN LINE (316, 344)-(316 + w, 364), _RGB32(62, 108, 180), BF
    END IF
    _DISPLAY
END SUB

'==================================================================
' Saving, loading, exporting
'==================================================================
SUB SaveScene (f AS STRING)
    DIM AS LONG ff, o, k, p
    DIM s AS STRING
    ff = FREEFILE
    OPEN f FOR OUTPUT AS #ff
    PRINT #ff, "POLYMOTION 1"
    PRINT #ff, "FRAMES"; endFrame; fpsRate
    PRINT #ff, "OPTIONS"; ABS(autoKey); ABS(easeOn); ABS(loopOn); ABS(lockScale); ABS(cullOn); ABS(gridOn)
    PRINT #ff, "CAMERA " + LTRIM$(STR$(camYaw)) + " " + LTRIM$(STR$(camPitch)) + " " + LTRIM$(STR$(camDist)) + " " + LTRIM$(STR$(camTX)) + " " + LTRIM$(STR$(camTY)) + " " + LTRIM$(STR$(camTZ))
    FOR o = 1 TO objCount
        PRINT #ff, "OBJECT " + objName(o)
        PRINT #ff, "SOURCE " + objSrc(o)
        PRINT #ff, "COLOR"; _RED32(objCol(o)); _GREEN32(objCol(o)); _BLUE32(objCol(o))
        s = "BASE"
        FOR p = 0 TO 8: s = s + " " + LTRIM$(STR$(ov(o, p))): NEXT
        PRINT #ff, s
        FOR k = 1 TO keyCount(o)
            s = "KEY " + LTRIM$(STR$(keyFr(o, k)))
            FOR p = 0 TO 8: s = s + " " + LTRIM$(STR$(keyV(o, k, p))): NEXT
            PRINT #ff, s
        NEXT
        PRINT #ff, "END"
    NEXT
    CLOSE #ff
    sceneFile = f
    dirty = 0
    _TITLE "PolyMotion v0.2 - " + f
    Status "Saved " + f
END SUB

SUB LoadScene (f AS STRING)
    DIM AS LONG ff, o, k, p, pos1, missing, cr, cg, cb
    DIM AS STRING l, cmd
    IF _FILEEXISTS(f) = 0 THEN Status "File not found.": EXIT SUB
    ff = FREEFILE
    OPEN f FOR INPUT AS #ff
    IF EOF(ff) THEN CLOSE #ff: Status "That file is empty.": EXIT SUB
    LINE INPUT #ff, l
    IF LEFT$(l, 10) <> "POLYMOTION" THEN
        CLOSE #ff
        _MESSAGEBOX "PolyMotion", "That isn't a PolyMotion scene file.", "error"
        EXIT SUB
    END IF
    ResetScene
    o = 0
    DO UNTIL EOF(ff)
        LINE INPUT #ff, l
        IF RIGHT$(l, 1) = CHR$(13) THEN l = LEFT$(l, LEN(l) - 1)
        pos1 = 1
        cmd = UCASE$(NextTok$(l, pos1))
        SELECT CASE cmd
            CASE "FRAMES"
                endFrame = VAL(NextTok$(l, pos1)): fpsRate = VAL(NextTok$(l, pos1))
                IF endFrame < 10 THEN endFrame = 10
                IF endFrame > 9999 THEN endFrame = 9999
                IF fpsRate < 1 OR fpsRate > 60 THEN fpsRate = 24
            CASE "OPTIONS"
                autoKey = (VAL(NextTok$(l, pos1)) <> 0)
                easeOn = (VAL(NextTok$(l, pos1)) <> 0)
                loopOn = (VAL(NextTok$(l, pos1)) <> 0)
                lockScale = (VAL(NextTok$(l, pos1)) <> 0)
                cullOn = (VAL(NextTok$(l, pos1)) <> 0)
                gridOn = (VAL(NextTok$(l, pos1)) <> 0)
            CASE "CAMERA"
                camYaw = VAL(NextTok$(l, pos1)): camPitch = VAL(NextTok$(l, pos1))
                camDist = VAL(NextTok$(l, pos1)): camTX = VAL(NextTok$(l, pos1))
                camTY = VAL(NextTok$(l, pos1)): camTZ = VAL(NextTok$(l, pos1))
                IF camDist < 1 THEN camDist = 12
            CASE "OBJECT"
                IF objCount < MAXOBJ THEN
                    objCount = objCount + 1: o = objCount
                    objName(o) = MID$(l, 8): objSrc(o) = "prim:cube"
                    objCol(o) = palCol(((o - 1) MOD 8) + 1): objMesh(o) = 0
                    FOR p = 0 TO 8: ov(o, p) = 0: NEXT
                    ov(o, 6) = 1: ov(o, 7) = 1: ov(o, 8) = 1
                    keyCount(o) = 0
                ELSE
                    o = 0
                END IF
            CASE "SOURCE"
                IF o > 0 THEN objSrc(o) = MID$(l, 8)
            CASE "COLOR"
                IF o > 0 THEN
                    cr = VAL(NextTok$(l, pos1)): cg = VAL(NextTok$(l, pos1)): cb = VAL(NextTok$(l, pos1))
                    objCol(o) = _RGB32(cr, cg, cb)
                END IF
            CASE "BASE"
                IF o > 0 THEN
                    FOR p = 0 TO 8: ov(o, p) = VAL(NextTok$(l, pos1)): NEXT
                END IF
            CASE "KEY"
                IF o > 0 THEN
                    IF keyCount(o) < MAXKEY THEN
                        keyCount(o) = keyCount(o) + 1: k = keyCount(o)
                        keyFr(o, k) = VAL(NextTok$(l, pos1))
                        FOR p = 0 TO 8: keyV(o, k, p) = VAL(NextTok$(l, pos1)): NEXT
                    END IF
                END IF
            CASE "END"
                IF o > 0 THEN
                    objMesh(o) = MeshFromSource&(objSrc(o))
                    IF objMesh(o) = 0 THEN
                        missing = missing + 1
                        objMesh(o) = MakePrimitive&("cube")
                    END IF
                END IF
                o = 0
        END SELECT
    LOOP
    CLOSE #ff
    sceneFile = f
    dirty = 0
    sel = 0: IF objCount > 0 THEN sel = 1
    curFrame = 0
    UpdateFrame
    _TITLE "PolyMotion v0.2 - " + f
    IF missing THEN
        _MESSAGEBOX "PolyMotion", LTRIM$(STR$(missing)) + " model file(s) couldn't be found, so cubes are shown in their place.", "warning"
    END IF
    Status "Opened " + f
END SUB

' Renders every frame to base_0000.png, base_0001.png ...
' Returns the number of frames written (or -1 if cancelled).
FUNCTION ExportTo& (fileStem AS STRING)
    DIM AS LONG f, saveF, wasPlaying, n
    DIM fn AS STRING
    saveF = curFrame: wasPlaying = playing: playing = 0
    n = 0
    FOR f = 0 TO endFrame
        curFrame = f
        UpdateFrame
        RenderScene 0
        fn = fileStem + "_" + RIGHT$("0000" + LTRIM$(STR$(f)), 4) + ".png"
        _SAVEIMAGE fn, vpImg
        n = n + 1
        IF (f AND 3) = 0 OR f = endFrame THEN
            ShowProgress "Exporting frame" + STR$(f) + " of" + STR$(endFrame) + "  (Esc to stop)", f / endFrame
        END IF
        IF _KEYHIT = 27 THEN n = -1: EXIT FOR
    NEXT
    curFrame = saveF
    UpdateFrame
    ExportTo& = n
END FUNCTION

SUB ExportFrames
    DIM AS STRING f, fileStem, msg, shortName
    DIM AS LONG n, i
    IF objCount = 0 THEN Status "Nothing to export yet - add a shape first.": EXIT SUB
    f = _SAVEFILEDIALOG$("Export PNG frames - choose a base name", "frame.png", "*.png", "PNG images")
    IF f = "" THEN EXIT SUB
    IF LCASE$(RIGHT$(f, 4)) = ".png" THEN fileStem = LEFT$(f, LEN(f) - 4) ELSE fileStem = f
    n = ExportTo&(fileStem)
    IF n < 0 THEN
        Status "Export stopped."
        EXIT SUB
    END IF
    shortName = fileStem
    FOR i = LEN(shortName) TO 1 STEP -1
        IF MID$(shortName, i, 1) = "/" OR MID$(shortName, i, 1) = "\" THEN shortName = MID$(shortName, i + 1): EXIT FOR
    NEXT
    msg = "Saved" + STR$(n) + " frames (" + shortName + "_0000.png ...)." + CHR$(10) + CHR$(10)
    msg = msg + "To turn them into a video with ffmpeg, run this in that folder:" + CHR$(10)
    msg = msg + "ffmpeg -framerate" + STR$(fpsRate) + " -i " + shortName + "_%04d.png -pix_fmt yuv420p " + shortName + ".mp4"
    _MESSAGEBOX "PolyMotion", msg, "info"
    Status "Exported" + STR$(n) + " frames."
END SUB

'==================================================================
' Self test (run with: PolyMotion -selftest outputfolder [model.obj])
'==================================================================
SUB SelfTest (outDir AS STRING, objFile AS STRING)
    DIM AS LONG n
    DIM od AS STRING
    od = outDir: IF od = "" THEN od = "."
    endFrame = 48
    AddShape "cube"
    SetKey 1, 0
    curFrame = 48: ov(1, 4) = 360: SetKey 1, 48
    ' --- build a snowman in the Model Maker
    sel = 0
    EnterModelMaker
    lockScale = -1
    AddShape "sphere": ov(1, 0) = 0: ov(1, 1) = 1: ov(1, 6) = 1: ov(1, 7) = 1: ov(1, 8) = 1: objCol(1) = _RGB32(240, 240, 245)
    AddShape "sphere": ov(2, 1) = 2.5: ov(2, 6) = 0.7: ov(2, 7) = 0.7: ov(2, 8) = 0.7: objCol(2) = _RGB32(240, 240, 245)
    AddShape "sphere": ov(3, 1) = 3.6: ov(3, 6) = 0.5: ov(3, 7) = 0.5: ov(3, 8) = 0.5: objCol(3) = _RGB32(240, 240, 245)
    AddShape "cone": ov(4, 1) = 3.6: ov(4, 2) = 0.6: ov(4, 3) = 90: ov(4, 6) = 0.1: ov(4, 7) = 0.3: ov(4, 8) = 0.1: objCol(4) = _RGB32(245, 140, 40)
    AddShape "sphere": ov(5, 0) = -0.2: ov(5, 1) = 3.75: ov(5, 2) = 0.45: ov(5, 6) = 0.07: ov(5, 7) = 0.07: ov(5, 8) = 0.07: objCol(5) = _RGB32(20, 20, 20)
    sel = 5: DuplicatePart: ov(6, 0) = 0.2
    AddShape "cylinder": ov(7, 1) = 4.15: ov(7, 6) = 0.55: ov(7, 7) = 0.05: ov(7, 8) = 0.55: objCol(7) = _RGB32(30, 30, 40)
    AddShape "cylinder": ov(8, 1) = 4.45: ov(8, 6) = 0.35: ov(8, 7) = 0.3: ov(8, 8) = 0.35: objCol(8) = _RGB32(30, 30, 40)
    AddShape "wedge": ov(9, 0) = 2: ov(9, 1) = 0.5: ov(9, 6) = 0.5: ov(9, 7) = 0.5: ov(9, 8) = 0.5
    AddShape "pyramid": ov(10, 0) = -2: ov(10, 1) = 0.5: ov(10, 6) = 0.5: ov(10, 7) = 0.5: ov(10, 8) = 0.5
    modelName = "Snowman"
    sel = 4
    DrawAll
    _SAVEIMAGE od + "/maker.png", 0
    SaveModelObj od + "/snowman.obj", BuildRecipe$, "Snowman"
    LeaveModelMaker -1
    ' re-import the saved file as a second copy, and animate it
    AddOBJFile od + "/snowman.obj"
    ov(objCount, 0) = -4: SetKey objCount, 0
    curFrame = 48: ov(objCount, 4) = 180: ov(objCount, 0) = -2: SetKey objCount, 48
    IF objFile <> "" THEN AddOBJFile objFile
    curFrame = 24: UpdateFrame
    sel = 2
    camDist = 16
    DrawAll
    _SAVEIMAGE od + "/scene.png", 0
    ' edit the first snowman again
    EnterModelMaker
    DrawAll
    _SAVEIMAGE od + "/maker2.png", 0
    LeaveModelMaker 0
    n = ExportTo&(od + "/frame")
    SaveScene od + "/test.pmo"
    LoadScene od + "/test.pmo"
    SaveScene od + "/test2.pmo"
    curFrame = 24: UpdateFrame: camDist = 16
    DrawAll
    _SAVEIMAGE od + "/reloaded.png", 0
    PRINT n; numMesh; numV
END SUB
