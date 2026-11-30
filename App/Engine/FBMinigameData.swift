import Foundation

/// IDs are the `UnknownEnum.Value_N` keys used by get_minigame_data() in
/// MinigameData.gml. Keeping the raw values lets saved tokens/high scores line
/// up with the PC build instead of being renumbered by the native port.
enum FBMinigameID: Int {
    case fredsweeper = 0
    case airAdventure = 1
    case chompingWithChica = 2
    case puppetPatrol = 3
    case harePairs = 4
    case piratePlunder = 5
    case circusSorter = 6
    case goldenFazsweep = 7
    case mangleTangleMania = 8
    case cupcakeClicker = 9
    case scottsSlots = 10
    case tipsyTapper = 11
    case midnightMotorist = 12
    case doofPix = 13
    case trashStacker = 14
    case endoChase = 15
    case foxyEXE = 666
}

/// Return value of get_minigame_data(arg0): { Object, Name, Desc }.
/// `objectName` records the GameMaker object so the port can map it to a native
/// scene without losing the relationship to the decompiled source.
struct FBMinigameInfo {
    let id: Int
    let name: String
    let desc: String
    let objectName: String
    let isTimed: Bool

    /// timer_based_minigame() in MinigameData.gml: 0, 4 and 7.
    var isTimerBased: Bool { [0, 4, 7].contains(id) }
}

enum FBMinigameData {
    static func info(for id: Int) -> FBMinigameInfo {
        switch id {
        case 0:
            return FBMinigameInfo(id: id, name: "Fredsweeper", objectName: "oMinigame_FreddyFazsweep",
                desc: "Clear out all the blank tiles, but watch out for Freddles! The numbers on each tile will let you know how many Freddles are in the tiles adjacent to it. Left click to clear a tile and right click to mark it.", isTimed: false)
        case 1:
            return FBMinigameInfo(id: id, name: "Air Adventure", objectName: "oMinigame_AirAdventure",
                desc: "Help BB navigate through the clouds! Left click to rise and space to pause. Passing ten clouds in a row will increase your multiplier!", isTimed: false)
        case 2:
            return FBMinigameInfo(id: id, name: "Chomping With Chica", objectName: "oMinigame_ChicasFeedingFrenzy",
                desc: "Hold the left mouse button to eat the pizzas coming your way, but watch out for bombs! Rack up combos to earn tokens! Press space to pause / unpause.", isTimed: false)
        case 3:
            return FBMinigameInfo(id: id, name: "Puppet Patrol", objectName: "oMinigame_PuppetPatrol",
                desc: "Help the Marionette find its assigned child! Click on the kid it requests to earn a point. If you spot a crying child, you can click on it for bonus points! Hold right click to turn on your flashlight, but be sure not to run out of battery.", isTimed: false)
        case 4:
            return FBMinigameInfo(id: id, name: "Hare Pairs", objectName: "oMinigame_HarePairs",
                desc: "Clear out the deck by matching pairs of cards adjacent to one another! Left click to select a card and then left click a matching card next to it vertically, horizontally, or diagonally. If you clear out the entire board, you win!", isTimed: true)
        case 5:
            return FBMinigameInfo(id: id, name: "Pirate Plunder", objectName: "oMinigame_PiratePlunder",
                desc: "Plunder Seagoon's treasure and get back to your pirate ship! If you get grabbed by Seagoon's tentacles, it's game over. Use the left and right mouse buttons to move. Hold the right mouse button while at the treasure chest to collect treasure.", isTimed: false)
        case 6:
            return FBMinigameInfo(id: id, name: "Circus Sorter", objectName: "oMinigame_CircusSorter",
                desc: "Drag the Bidybabs to Baby and the Minireenas to Ballora! Left click to pick up either. Taking too long to sort a bot or sorting one to the wrong side will result in a jumpscare.", isTimed: false)
        case 7:
            return FBMinigameInfo(id: id, name: "Golden Fredsweeper", objectName: "oMinigame_GoldenFazsweep",
                desc: "A harder version of Fredsweeper, with four times the tiles! Beat this game to earn a huge token bonus!", isTimed: true)
        case 8:
            return FBMinigameInfo(id: id, name: "Mangle Tangle Mania", objectName: "oMinigame_MangleTangleMania",
                desc: "Collect gears to put Mangle back together! The more you grab, the more tokens you'll earn. Watch out, though - if you run into yourself or a wall, it's game over! Use the WASD keys to move. The game will only run when moused over!", isTimed: false)
        case 9:
            return FBMinigameInfo(id: id, name: "Cupcake Clicker", objectName: "oMinigame_CupcakeClicker",
                desc: "Click the cupcake! Every 5 clicks grants 1 token. Be sure to not fill the meter!", isTimed: false)
        case 10:
            return FBMinigameInfo(id: id, name: "Scott's Slots", objectName: "oMinigame_ScottsSlots",
                desc: "Who doesn't love a good old-fashioned slot machine? Bet your tokens for the chance to win big! The more tokens you bet, the more lines you can score across. Each animatronic has a different token value!", isTimed: false)
        case 11:
            return FBMinigameInfo(id: id, name: "Tipsy Tapper", objectName: "oMinigame_TipsyTapper",
                desc: "Serve root beer to your thirsty customers! Hold either mouse button to fill up a mug, and release to slide it down the counter. You earn tokens by serving customers and catching the mugs they send back. Don't let any mugs fall off the counter!", isTimed: false)
        case 12:
            return FBMinigameInfo(id: id, name: "Midnight Motorist", objectName: "oMinigame_MidnightMotorist",
                desc: "Dodge the other cars on the highway and cross the finish line to earn points! Hold the right mouse button to speed up and left mouse button to brake. You earn more tokens for longer combos.", isTimed: false)
        case 13:
            return FBMinigameInfo(id: id, name: "DoofPix", objectName: "oMinigame_DoofPix",
                desc: "Use the clues to chisel out a picture! Each number represents a consecutive set of tiles in a column or row. Your first click will clear out a row and a column for free, but each wrong guess afterwards will decrease your final payout. Left click to chisel tiles and right click to mark them!", isTimed: false)
        case 14:
            return FBMinigameInfo(id: id, name: "Trash Stacker", objectName: "oMinigame_TrashStacker",
                desc: "Stack blocks and make lines to score points! Use WASD to move blocks, space to quickdrop, shift to store and the left/right mouse buttons to rotate. The game will only run when moused over!", isTimed: false)
        case 15:
            return FBMinigameInfo(id: id, name: "Endo Chase", objectName: "oMinigame_EndoChase",
                desc: "The animatronics want to stuff you into a suit! Dodge them, collect all the tokens scattered across the maze, and grab lightbulbs to turn the animatronics temporarily vulnerable. Cupcakes will grant bonus points. Use WASD to move. The game will only run when moused over!", isTimed: false)
        case 666:
            return FBMinigameInfo(id: id, name: "Foxy.EXE", objectName: "oFoxyEXE",
                desc: "", isTimed: false)
        default:
            return FBMinigameInfo(id: id, name: "???", objectName: "oMinigameParent",
                desc: "???", isTimed: false)
        }
    }

    /// Ordered catalog including the special 666 entry last, matching the
    /// order the cabinet/extras menus iterate in the decompiled scripts.
    static var all: [FBMinigameInfo] {
        (0...15).map { info(for: $0) } + [info(for: 666)]
    }

    /// initialize_minigame_scores() uses global.HiScores (not HiScoresOverall):
    /// 360 for Fredsweeper/Hare Pairs, 1200 for Golden Fredsweeper.
    static func defaultHiScore(for id: Int) -> Int {
        switch id {
        case 0, 4: return 360
        case 7: return 1200
        default: return 0
        }
    }
}
