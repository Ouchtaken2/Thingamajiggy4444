import UIKit

/// Native Trash Stacker minigame ported from 2.2.3 GML
/// `oMinigame_TrashStacker_Create_0/Step_0/Draw_0/Other_10.gml`.
/// Semantics: 10x40 Tetris-like board, 7-bag, SRS kicks (including 180), hold,
/// DAS/ARR/SDF, lock delay/resets, hard drop, T-spin/immobile spin detection,
/// line clears with score/attack/token/level/B2B/combo/all-clear, pause/death.
/// Simplified: no minigame-window mouse gating (always active), touch controls
/// mapped to actions/buttons, sTrashStacker_Blocks drawn from manifest; moon/trophy
/// hooks and carnie_check not ported.
final class TrashStackerScene: FBScene {
    let title = "Trash Stacker"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 160, height: 144)

    private let boardW = 10
    private let boardH = 40
    private let pieces: [[[Int]]] = [
        [],
        [[0,0,0,0],[1,1,1,1],[0,0,0,0],[0,0,0,0]], // I
        [[2,0,0],[2,2,2],[0,0,0]],                   // J
        [[0,0,3],[3,3,3],[0,0,0]],                   // L
        [[0,4,4],[0,4,4],[0,0,0]],                   // O
        [[0,5,5],[5,5,0],[0,0,0]],                   // S
        [[0,6,0],[6,6,6],[0,0,0]],                   // T
        [[7,7,0],[0,7,7],[0,0,0]]                    // Z
    ]
    private let pieceColors: [UIColor] = [
        .white,
        UIColor(red: 85/255, green: 205/255, blue: 156/255, alpha: 1),
        UIColor(red: 0, green: 141/255, blue: 255/255, alpha: 1),
        UIColor(red: 207/255, green: 131/255, blue: 84/255, alpha: 1),
        UIColor(red: 222/255, green: 195/255, blue: 91/255, alpha: 1),
        UIColor(red: 165/255, green: 214/255, blue: 87/255, alpha: 1),
        UIColor(red: 163/255, green: 94/255, blue: 185/255, alpha: 1),
        UIColor(red: 208/255, green: 78/255, blue: 85/255, alpha: 1)
    ]

    private var initializeRunFlag = true
    private var paused = false
    private var dead = false
    private var deathTimer = 0
    private var grid: [Int] = []
    private var bag: [Int] = []
    private var holdPiece = -1
    private var canHold = true
    private var activePiece = -1
    private var activeX = 3.0
    private var activeY = 19.0
    private var activeRot = 0
    private var lowestY = 19
    private var lockTimer = 0
    private var lockResets = 0
    private var lastMoveRotate = false
    private var lastKickIndex = 0
    private var spinKicked = false
    private var isImmobile = false
    private var dasTimer = 0
    private var dasDir = 0
    private var arrTimer = 0
    private var dcdTimer = 0
    private var hardDropLockoutTimer = 0
    private var combo = 0
    private var b2b = 0
    private var clearText = ""
    private var clearAttack = 0
    private var clearTextTimer = 0
    private var allClearTimer = 0
    private var level = 1
    private var score = 0
    private var linesClearedTotal = 0
    private var tokenFraction = 0.0
    private var linesToLevelBase = 8
    private var linesToLevelScale = 2
    private var levelLinesRemaining = 8

    private let arr = 2, das = 10, dcd = 2, sdf = 16.0, lockDelayMax = 30
    private let yOffsetGlob = 0
    private let preventAccidentalHardDrops = true
    private let hardDropPreventWindow = 6
    private let finalAttackMultiplier = 2.15
    private let levelsToMult2 = 20.0

    // Inputs sampled per frame
    private var inLeft = false, inRight = false, inSD = false, inHD = false
    private var inCCW = false, inCW = false, in180 = false, inHold = false
    // Touch helpers (DAS/ARR-friendly hold)
    private var pointerDown = false
    private var pointerPos = CGPoint.zero
    private var pointerHeldLeft = false
    private var pointerHeldRight = false
    private var pointerHeldSD = false

    func update(_ dt: TimeInterval) {
        if initializeRunFlag { resetGame() }
        if dead {
            deathTimer += 1
            if deathTimer >= 120 { resetGame() }
            clearInputs()
            return
        }
        if paused { clearInputs(); return }

        if hardDropLockoutTimer > 0 { hardDropLockoutTimer -= 1 }
        var hd = inHD
        if preventAccidentalHardDrops && hardDropLockoutTimer > 0 { hd = false }

        // Hold
        if inHold && canHold {
            FBAudio.shared.playSFX("sfxBitPlace")
            if holdPiece == -1 {
                holdPiece = activePiece
                spawnPiece(popBag())
            } else {
                let temp = holdPiece
                holdPiece = activePiece
                spawnPiece(temp)
            }
            canHold = false
            if bag.count <= 7 { generateBag() }
        }

        var movedHorizontally = false
        var kicked = false
        if allClearTimer > 0 { allClearTimer -= 1 }

        // Rotation
        var actualRotChange = 0
        if in180 { actualRotChange = 2 }
        else if inCW { actualRotChange = 1 }
        else if inCCW { actualRotChange = 3 }
        if actualRotChange != 0 && activePiece != 4 {
            let newRot = (activeRot + actualRotChange) % 4
            let maxTests = (actualRotChange == 2) ? 6 : 5
            for test in 0..<maxTests {
                let kick = getKick(activePiece, activeRot, newRot, test)
                let kx = Double(kick.0), ky = Double(kick.1)
                if !checkCollision(activeX + kx, activeY + ky, newRot) {
                    activeX += kx; activeY += ky; activeRot = newRot
                    kicked = true; lastMoveRotate = true; lastKickIndex = test
                    spinKicked = test > 0
                    let immLeft = checkCollision(activeX - 1, activeY, activeRot)
                    let immRight = checkCollision(activeX + 1, activeY, activeRot)
                    let immUp = checkCollision(activeX, activeY - 1, activeRot)
                    let immDown = checkCollision(activeX, activeY + 1, activeRot)
                    isImmobile = immLeft && immRight && immUp && immDown
                    break
                }
            }
        }

        // DAS/ARR horizontal
        let dir = (inRight ? 1 : 0) - (inLeft ? 1 : 0)
        if dcdTimer > 0 {
            dcdTimer -= 1
        } else if dir != 0 {
            if dasDir != dir {
                dasTimer = 0; dasDir = dir
                if !checkCollision(activeX + Double(dir), activeY, activeRot) {
                    activeX += Double(dir); movedHorizontally = true
                    lastMoveRotate = false; spinKicked = false; isImmobile = false
                }
            } else {
                dasTimer += 1
                if dasTimer >= das {
                    arrTimer += 1
                    if arrTimer >= arr {
                        arrTimer = 0
                        while !checkCollision(activeX + Double(dir), activeY, activeRot) {
                            activeX += Double(dir); movedHorizontally = true
                            lastMoveRotate = false; spinKicked = false; isImmobile = false
                            if arr > 0 { break }
                        }
                    }
                }
            }
        } else {
            dasTimer = 0; dasDir = 0
        }
        if movedHorizontally || kicked {
            FBAudio.shared.playSFX("sfxBitThud")
        }

        let isTouchingGround = checkCollision(activeX, activeY + 1, activeRot)
        if (movedHorizontally || kicked) && isTouchingGround {
            if lockResets < 15 { lockTimer = 0; lockResets += 1 }
        }

        let prevY = Int(floor(activeY))
        let secPerRow = pow(max(0.1, 0.8 - (Double(level - 1) * 0.007)), Double(level - 1))
        let gravitySpeed = 1.0 / secPerRow / 60.0
        var dropAmt = gravitySpeed
        if inSD {
            dropAmt *= sdf
            if sdf >= 69 { dropAmt = 99999 }
        }
        let ySteps = Int(floor(dropAmt))
        let remainder = dropAmt - Double(ySteps)
        for _ in 0..<max(0, ySteps) {
            if !checkCollision(activeX, activeY + 1, activeRot) { activeY += 1 }
            else { break }
        }
        if !checkCollision(activeX, activeY + remainder, activeRot) { activeY += remainder }
        else { activeY = floor(activeY) }
        let actualYDrop = Int(floor(activeY)) - prevY
        if inSD && actualYDrop > 0 { score += actualYDrop }
        if Int(floor(activeY)) > prevY { lastMoveRotate = false; spinKicked = false; isImmobile = false }
        if Int(floor(activeY)) > lowestY { lowestY = Int(floor(activeY)); lockTimer = 0; lockResets = 0 }

        var locked = false
        if hd {
            var hdDist = 0
            while !checkCollision(activeX, activeY + 1, activeRot) { activeY += 1; hdDist += 1 }
            if hdDist > 0 { lastMoveRotate = false; spinKicked = false; isImmobile = false; score += hdDist * 2 }
            locked = true
            FBAudio.shared.playSFX("sfxBitCrunch")
        } else if checkCollision(activeX, activeY + 1, activeRot) {
            lockTimer += 1
            if lockTimer >= lockDelayMax { locked = true; if preventAccidentalHardDrops { hardDropLockoutTimer = hardDropPreventWindow } }
        }

        if clearTextTimer > 0 { clearTextTimer -= 1; if clearTextTimer == 0 { clearText = ""; clearAttack = 0 } }
        if locked { lockPiece() }
        clearInputs()
    }

    private func lockPiece() {
        let shape = pieces[activePiece]
        let size = shape.count
        for r in 0..<size {
            for c in 0..<size {
                let (srcR, srcC) = rotSrc(r: r, c: c, size: size, rot: activeRot)
                let cell = shape[srcR][srcC]
                if cell != 0 {
                    let gx = Int(floor(activeX)) + c
                    let gy = Int(floor(activeY)) + r
                    if gx >= 0 && gx < boardW && gy >= 0 && gy < boardH {
                        grid[gy * boardW + gx] = cell
                    }
                }
            }
        }

        // Spin detection
        var isSpin = false
        var isMini = false
        if lastMoveRotate {
            if activePiece == 6 { // T
                let tx = Int(floor(activeX)), ty = Int(floor(activeY))
                func filled(_ x: Int, _ y: Int) -> Int {
                    if x < 0 || y < 0 || x >= boardW || y >= boardH { return 1 }
                    return grid[y * boardW + x] != 0 ? 1 : 0
                }
                let tl = filled(tx, ty), tr = filled(tx+2, ty), bl = filled(tx, ty+2), br = filled(tx+2, ty+2)
                let frontBack: (Int, Int)
                switch activeRot {
                case 0: frontBack = (tl+tr, bl+br)
                case 1: frontBack = (tr+br, tl+bl)
                case 2: frontBack = (bl+br, tl+tr)
                default: frontBack = (tl+bl, tr+br)
                }
                if frontBack.0 + frontBack.1 >= 3 {
                    isSpin = true
                    if frontBack.0 == 1 && lastKickIndex != 4 { isMini = true }
                }
            } else if isImmobile {
                isSpin = true; isMini = true
            }
        }

        // Line clear
        var linesCleared = 0
        var gy = 0
        while gy < boardH {
            var full = true
            for gx in 0..<boardW { if grid[gy*boardW+gx] == 0 { full = false; break } }
            if full {
                linesCleared += 1
                for sy in stride(from: gy, through: 1, by: -1) {
                    for gx in 0..<boardW { grid[sy*boardW+gx] = grid[(sy-1)*boardW+gx] }
                }
                for gx in 0..<boardW { grid[gx] = 0 }
            } else { gy += 1 }
        }

        var isAllClear = false
        if linesCleared > 0 {
            isAllClear = !grid.contains(where: { $0 != 0 })
            if isAllClear { allClearTimer = 120 }
        }

        let effLines = min(linesCleared, 4)
        if effLines > 0 || isSpin {
            var clearStr = ""
            var baseAttack = 0
            let pName = ["","I","J","L","O","S","T","Z"][activePiece]
            if isSpin {
                let sType = effLines == 2 ? "D" : effLines == 3 ? "T" : effLines == 4 ? "Q" : "S"
                clearStr = effLines == 0 ? "\(pName)S" : "\(pName)S\(sType)"
                if isMini { clearStr += "M" }
                if !isMini {
                    if effLines == 1 { baseAttack = 4 }
                    else if effLines == 2 { baseAttack = 8 }
                    else if effLines == 3 { baseAttack = 12 }
                } else {
                    if effLines == 1 { baseAttack = 1 }
                    else if effLines == 2 { baseAttack = 2 }
                    else if effLines == 3 { baseAttack = 4 }
                    else if effLines == 4 { baseAttack = 7 }
                }
            } else if effLines == 1 { clearStr = "SING"; baseAttack = 1 }
            else if effLines == 2 { clearStr = "DOUB"; baseAttack = 2 }
            else if effLines == 3 { clearStr = "TRIP"; baseAttack = 4 }
            else if effLines == 4 { clearStr = "QUAD"; baseAttack = 7 }

            let isDifficult = effLines == 4 || isSpin || isAllClear
            var actionScore = 0
            if isSpin {
                if isMini {
                    actionScore = [100,200,400,800,1600][min(4,effLines)]
                } else {
                    actionScore = [400,800,1200,1600,2600][min(4,effLines)]
                }
            } else {
                actionScore = [0,100,300,500,800][effLines]
            }
            let b2bMult = (isDifficult && effLines > 0 && b2b > 0) ? 1.5 : 1.0
            var earnedPoints = Int(Double(actionScore) * b2bMult * Double(level))
            if isAllClear { earnedPoints += 3500 * level }
            if effLines > 0 { earnedPoints += 50 * combo * level }
            score += earnedPoints

            if isDifficult && effLines > 0 {
                var b2bBonus = 0
                if b2b >= 2 && b2b <= 3 { b2bBonus = 2 }
                else if b2b >= 4 && b2b <= 8 { b2bBonus = 4 }
                else if b2b >= 9 && b2b <= 24 { b2bBonus = 6 }
                else if b2b >= 25 && b2b <= 67 { b2bBonus = 8 }
                else if b2b >= 68 && b2b <= 185 { b2bBonus = 10 }
                else if b2b >= 186 && b2b <= 504 { b2bBonus = 12 }
                else if b2b >= 505 && b2b <= 1370 { b2bBonus = 14 }
                else if b2b >= 1371 { b2bBonus = 16 }
                baseAttack += b2bBonus
                b2b += 1
            } else if effLines > 0 {
                b2b = 0
            }

            var finalAttack = 0
            let comboMultiplier = combo
            let isFullSpin = isSpin && !isMini
            if baseAttack > 0 {
                if !isFullSpin && effLines == 1 {
                    finalAttack = Int(floor(Double(baseAttack) * log(1.0 + Double(max(2, min(comboMultiplier, 3))) + (1.25 * Double(comboMultiplier)))))
                } else {
                    finalAttack = Int(floor(Double(baseAttack) * (1.0 + (0.5 * Double(comboMultiplier)))))
                }
            } else if combo >= 2 && effLines > 0 {
                finalAttack = Int(floor(log(1.0 + (1.25 * Double(comboMultiplier)))))
            }
            var allClearBonus = 0
            if isAllClear { allClearBonus = 15 }
            finalAttack += allClearBonus
            finalAttack = Int(round(Double(finalAttack) * finalAttackMultiplier))

            if effLines > 0 {
                combo += 1
                clearText = clearStr
                clearAttack = finalAttack
                clearTextTimer = 60
                linesClearedTotal += linesCleared
                levelLinesRemaining -= linesCleared
                while levelLinesRemaining <= 0 && level < 20 {
                    level += 1
                    linesToLevelBase += linesToLevelScale
                    levelLinesRemaining += linesToLevelBase
                }
                FBAudio.shared.playSFX("sfxBitPlace")
                let tokenMult = 1.0 + (Double(level - 1) / levelsToMult2)
                tokenFraction += Double(finalAttack) * tokenMult
                let tokensToAdd = Int(floor(tokenFraction))
                if tokensToAdd > 0 {
                    FBGameState.shared.tokens += tokensToAdd
                    tokenFraction -= Double(tokensToAdd)
                    FBAudio.shared.playSFX("sfxBitCollect")
                    FBGameState.shared.addTokensPerMinigame(id: 14, amount: tokensToAdd)
                }
                if isDifficult { FBAudio.shared.playSFX("sfxBitBoost") }
            } else if isSpin && effLines == 0 {
                clearText = clearStr; clearAttack = 0; clearTextTimer = 60
            }
        } else {
            combo = 0
        }

        canHold = true
        spawnPiece(popBag())
        if bag.count <= 7 { generateBag() }
        updateHiScores()
    }

    private func updateHiScores() {
        let visualScore = min(Int(floor(Double(score) / 10.0)), 9999)
        let state = FBGameState.shared
        if state.hiScores[14] < visualScore { state.setRunHiScore(id: 14, value: visualScore) }
        let overall = state.records.hiScoresOverall.count > 14 ? state.records.hiScoresOverall[14] : 0
        if visualScore > overall { state.setOverallHiScore(id: 14, value: visualScore) }
    }

    // MARK: - Input
    func perform(_ action: FBAction) {
        switch action {
        case .menu, .systemPause:
            paused.toggle()
            if paused {
                pointerDown = false; pointerHeldLeft = false; pointerHeldRight = false; pointerHeldSD = false
                clearInputs()
            }
        case .primary:
            if paused { paused = false; return }
            inHD = true // space/hard drop
        case .secondary:
            if paused { paused = false; return }
            inCW = true
        case .extra:
            if paused { paused = false; return }
            inHold = true
        case .left:
            if paused { paused = false; return }
            inLeft = true
        case .right:
            if paused { paused = false; return }
            inRight = true
        case .down:
            if paused { paused = false; return }
            inSD = true
        case .up:
            if paused { paused = false; return }
            inCCW = true // map up to CCW rotate for touch; 180 not directly mapped
        case .pointer(let raw, let phase):
            let p = FBRenderer.logicalPoint(raw, logical: surface, in: viewport)
            pointerPos = p
            if phase == .began {
                if paused { paused = false; return }
                pointerDown = true
                // Touch controls: bottom buttons / board sides
                handlePointerTap(p)
                updatePointerHold(p)
            } else if phase == .moved {
                if pointerDown { updatePointerHold(p) }
            } else if phase == .ended || phase == .cancelled {
                pointerDown = false
                pointerHeldLeft = false
                pointerHeldRight = false
                pointerHeldSD = false
            }
        }
    }

    private func handlePointerTap(_ p: CGPoint) {
        // Simple touch zones: top corners rotate/hold, bottom center hard drop.
        if p.y < 18 {
            if p.x < 40 { inHold = true }
            else if p.x > 120 { inCCW = true }
            else { inCW = true }
            return
        }
        if p.y > 126 {
            if p.x >= 54 && p.x <= 106 { inHD = true }
            return
        }
        // Board/body taps: rotate on upper middle, soft drop on lower middle.
        let bx: CGFloat = 40, bw: CGFloat = 80
        if p.x >= bx && p.x <= bx + bw {
            if p.y > 100 { inSD = true } else { inCW = true }
        }
    }

    /// Hold-to-move: while finger is down, steer toward the touched board side.
    private func updatePointerHold(_ p: CGPoint) {
        let bx: CGFloat = 40, bw: CGFloat = 80
        pointerHeldLeft = p.x < bx
        pointerHeldRight = p.x > bx + bw
        pointerHeldSD = pointerDown && p.y > 100 && p.x >= bx && p.x <= bx + bw
        if p.y > 126 {
            // Bottom side zones act as held movement (except center hard-drop tap).
            pointerHeldLeft = p.x < 54
            pointerHeldRight = p.x > 106
            pointerHeldSD = false
        }
    }

    private func clearInputs() {
        // Tap actions are one-shot; held direction/soft-drop come from pointer state.
        inLeft = pointerHeldLeft
        inRight = pointerHeldRight
        inSD = pointerHeldSD
        inHD = false
        inCCW = false; inCW = false; in180 = false; inHold = false
    }

    func suspend() { paused = true; pointerDown = false; pointerHeldLeft = false; pointerHeldRight = false; pointerHeldSD = false; clearInputs() }
    func resume() {}

    // MARK: - Piece logic
    private func generateBag() {
        var newBag = [1,2,3,4,5,6,7]
        newBag.shuffle()
        bag.append(contentsOf: newBag)
    }
    private func popBag() -> Int { if bag.isEmpty { generateBag() }; return bag.removeFirst() }

    private func rotSrc(r: Int, c: Int, size: Int, rot: Int) -> (Int, Int) {
        switch rot {
        case 1: return (size - 1 - c, r)
        case 2: return (size - 1 - r, size - 1 - c)
        case 3: return (c, size - 1 - r)
        default: return (r, c)
        }
    }

    private func checkCollision(_ px: Double, _ py: Double, _ rot: Int) -> Bool {
        let ipx = Int(floor(px)), ipy = Int(floor(py))
        let shape = pieces[activePiece]
        let size = shape.count
        for r in 0..<size {
            for c in 0..<size {
                let (srcR, srcC) = rotSrc(r: r, c: c, size: size, rot: rot)
                if shape[srcR][srcC] != 0 {
                    let gx = ipx + c, gy = ipy + r
                    if gx < 0 || gx >= boardW || gy >= boardH { return true }
                    if gy < 0 { continue }
                    if grid[gy*boardW+gx] != 0 { return true }
                }
            }
        }
        return false
    }

    private func spawnPiece(_ p: Int) {
        dcdTimer = dcd
        activePiece = p
        activeRot = 0
        activeY = Double(19 + yOffsetGlob)
        activeX = 3
        if p == 4 { activeX = 3 }
        else if p == 1 { activeY = Double(18 + yOffsetGlob) }
        lowestY = Int(floor(activeY))
        lockTimer = 0; lockResets = 0
        lastMoveRotate = false; lastKickIndex = 0; spinKicked = false; isImmobile = false
        if checkCollision(activeX, activeY, activeRot) {
            dead = true
            FBAudio.shared.playSFX("sfxBitFail")
        }
    }

    private func resetGame() {
        dead = false; deathTimer = 0
        grid = Array(repeating: 0, count: boardW * boardH)
        level = 1; score = 0; linesClearedTotal = 0; tokenFraction = 0
        bag = []; holdPiece = -1; canHold = true; activePiece = -1
        dasTimer = 0; dasDir = 0; arrTimer = 0; dcdTimer = 0
        lockTimer = 0; lockResets = 0; lastMoveRotate = false; lastKickIndex = 0
        spinKicked = false; isImmobile = false
        pointerDown = false; pointerHeldLeft = false; pointerHeldRight = false; pointerHeldSD = false
        combo = 0; b2b = 0; clearText = ""; clearAttack = 0; clearTextTimer = 0; allClearTimer = 0
        linesToLevelBase = 8; linesToLevelScale = 2; levelLinesRemaining = 8
        hardDropLockoutTimer = 0
        paused = false
        generateBag(); spawnPiece(popBag()); generateBag()
        initializeRunFlag = false
        clearInputs()
    }

    // MARK: - SRS kicks
    private func getKick(_ piece: Int, _ from: Int, _ to: Int, _ test: Int) -> (Int, Int) {
        if test == 0 { return (0,0) }
        let state = "\(from)\(to)"
        if piece != 1 {
            switch state {
            case "01": return [( -1,0),(-1,-1),(0,2),(-1,2)][test-1]
            case "10": return [(1,0),(1,1),(0,-2),(1,-2)][test-1]
            case "12": return [(1,0),(1,1),(0,-2),(1,-2)][test-1]
            case "21": return [(-1,0),(-1,-1),(0,2),(-1,2)][test-1]
            case "23": return [(1,0),(1,-1),(0,2),(1,2)][test-1]
            case "32": return [(-1,0),(-1,1),(0,-2),(-1,-2)][test-1]
            case "30": return [(-1,0),(-1,1),(0,-2),(-1,-2)][test-1]
            case "03": return [(1,0),(1,-1),(0,2),(1,2)][test-1]
            default: break
            }
        } else {
            switch state {
            case "01": return [(-2,0),(1,0),(-2,1),(1,-2)][test-1]
            case "10": return [(2,0),(-1,0),(2,-1),(-1,2)][test-1]
            case "12": return [(-1,0),(2,0),(-1,-2),(2,1)][test-1]
            case "21": return [(1,0),(-2,0),(1,2),(-2,-1)][test-1]
            case "23": return [(2,0),(-1,0),(2,-1),(-1,2)][test-1]
            case "32": return [(-2,0),(1,0),(-2,1),(1,-2)][test-1]
            case "30": return [(1,0),(-2,0),(1,2),(-2,-1)][test-1]
            case "03": return [(-1,0),(2,0),(-1,-2),(2,1)][test-1]
            default: break
            }
        }
        if abs(from - to) == 2 {
            switch state {
            case "02": return [(0,-1),(1,-1),(-1,-1),(1,0),(-1,0)][test-1]
            case "20": return [(0,1),(-1,1),(1,1),(-1,0),(1,0)][test-1]
            case "13": return [(1,0),(1,-2),(1,-1),(0,-2),(0,-1)][test-1]
            case "31": return [(-1,0),(-1,-2),(-1,-1),(0,-2),(0,-1)][test-1]
            default: break
            }
        }
        return (0,0)
    }

    // MARK: - Draw
    func draw(in context: CGContext, bounds: CGRect) {
        let r = FBRenderer.fitRect(logical: surface, in: bounds)
        let s = r.width / surface.width
        if initializeRunFlag { resetGame() }
        let texC = UIColor(red: 51/255, green: 43/255, blue: 0, alpha: 1)
        let texCLight = UIColor(red: 0, green: 239/255, blue: 208/255, alpha: 1)
        FBRenderer.fill(texC, rect: r, context: context)

        let boardX = r.origin.x + 40*s
        let boardY = r.origin.y
        FBRenderer.stroke(texCLight, rect: CGRect(x: boardX, y: boardY, width: 80*s, height: 144*s), width: 1, context: context)

        // Board
        for y in 22..<40 {
            for x in 0..<boardW {
                let cell = grid[y*boardW+x]
                if cell != 0 {
                    let px = boardX + CGFloat(x*8)*s
                    let py = boardY + CGFloat((y-22)*8)*s
                    drawBlock(cell, at: CGRect(x: px, y: py, width: 8*s, height: 8*s), context: context)
                }
            }
        }

        // Ghost + active
        if !dead && activePiece != -1 {
            let shape = pieces[activePiece]
            let size = shape.count
            var ghostY = activeY
            while !checkCollision(activeX, ghostY + 1, activeRot) { ghostY += 1 }
            for rr in 0..<size {
                for cc in 0..<size {
                    let (srcR, srcC) = rotSrc(r: rr, c: cc, size: size, rot: activeRot)
                    let cell = shape[srcR][srcC]
                    if cell != 0 {
                        let drawX = boardX + CGFloat((Int(floor(activeX)) + cc) * 8) * s
                        let ghostDrawY = boardY + CGFloat(((Int(floor(ghostY)) + rr) - 22) * 8) * s
                        if ghostDrawY >= boardY && Int(floor(ghostY)) != Int(floor(activeY)) {
                            drawBlock(0, at: CGRect(x: drawX, y: ghostDrawY, width: 8*s, height: 8*s), context: context)
                        }
                        let activeDrawY = boardY + CGFloat(((Int(floor(activeY)) + rr) - 22) * 8) * s
                        if activeDrawY >= boardY {
                            drawBlock(cell, at: CGRect(x: drawX, y: activeDrawY, width: 8*s, height: 8*s), context: context)
                        }
                    }
                }
            }
        }

        // HUD
        FBRenderer.text("HOLD", at: CGPoint(x: r.origin.x + 2*s, y: r.origin.y + 4*s), size: 6*s, color: texCLight, context: context)
        if holdPiece != -1 { drawMiniPiece(holdPiece, ox: r.origin.x + 8*s, oy: r.origin.y + 16*s, s: s, context: context) }
        FBRenderer.text("NEXT", at: CGPoint(x: r.origin.x + 125*s, y: r.origin.y + 4*s), size: 6*s, color: texCLight, context: context)
        let maxNext = min(5, bag.count)
        for n in 0..<maxNext {
            drawMiniPiece(bag[n], ox: r.origin.x + 128*s, oy: r.origin.y + CGFloat(16 + n*24)*s, s: s, context: context)
        }

        var popupY = r.origin.y + 50*s
        if !clearText.isEmpty { FBRenderer.text(clearText, at: CGPoint(x: r.origin.x + 2*s, y: popupY), size: 6*s, color: texCLight, context: context) }
        if clearAttack > 0 { popupY += 10*s; FBRenderer.text("(+\(clearAttack))", at: CGPoint(x: r.origin.x + 2*s, y: popupY), size: 6*s, color: texCLight, context: context) }
        popupY += 10*s
        if combo >= 2 { FBRenderer.text("CMB\(combo-1)", at: CGPoint(x: r.origin.x + 2*s, y: popupY), size: 6*s, color: texCLight, context: context); popupY += 10*s }
        if b2b > 1 { FBRenderer.text("B2B\(b2b-1)", at: CGPoint(x: r.origin.x + 2*s, y: popupY), size: 6*s, color: texCLight, context: context) }

        FBRenderer.text("PTS", at: CGPoint(x: r.origin.x + 2*s, y: r.origin.y + 125*s), size: 6*s, color: texCLight, context: context)
        let scoreStr = String(min(Int(floor(Double(score)/10.0)), 9999))
        FBRenderer.text(scoreStr, at: CGPoint(x: r.origin.x + 2*s, y: r.origin.y + 135*s), size: 6*s, color: texCLight, context: context)

        if allClearTimer > 0 {
            FBRenderer.text("ALL\nCLEAR", at: CGPoint(x: boardX + 40*s, y: boardY + 72*s), size: 8*s, color: texCLight, align: .center, context: context)
        }
        if paused {
            FBRenderer.fill(texC, rect: CGRect(x: r.origin.x, y: r.origin.y + 64*s, width: 160*s, height: 16*s), context: context)
            FBRenderer.text("TAP TO UNPAUSE", at: CGPoint(x: r.origin.x + 80*s, y: r.origin.y + 69*s), size: 7*s, color: texCLight, align: .center, context: context)
        }
        if dead {
            FBRenderer.fill(UIColor.black.withAlphaComponent(0.5), rect: r, context: context)
            FBRenderer.text("GAME OVER", at: CGPoint(x: r.origin.x + 80*s, y: r.origin.y + 68*s), size: 10*s, color: .white, align: .center, context: context)
        }

    }

    private func drawBlock(_ cell: Int, at rect: CGRect, context: CGContext) {
        let img = FBAssets.shared.frame(set: "trashBlocks", index: max(0, min(7, cell)))
        if let cg = img.cgImage { context.draw(cg, in: rect) }
        else { FBRenderer.fill(pieceColors[max(0, min(7, cell))], rect: rect, context: context); FBRenderer.stroke(.black, rect: rect, width: 0.5, context: context) }
    }
    private func drawMiniPiece(_ p: Int, ox: CGFloat, oy: CGFloat, s: CGFloat, context: CGContext) {
        let shape = pieces[p]; let size = shape.count
        for rr in 0..<size { for cc in 0..<size { let cell = shape[rr][cc]; if cell != 0 {
            let offX: CGFloat = (size == 4) ? -4*s : 0
            drawBlock(cell, at: CGRect(x: ox + CGFloat(cc*8)*s + offX, y: oy + CGFloat(rr*8)*s, width: 8*s, height: 8*s), context: context)
        }}}
    }
}
