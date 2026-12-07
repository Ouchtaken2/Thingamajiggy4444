import UIKit

/// Native DoofPix minigame ported from 2.2.3 GML
/// `oMinigame_DoofPix_Create_0.gml` / `Draw_0.gml`.
/// Semantics: 10x10 picross; first click reveals row+column for free; left click
/// chisels (wrong -> marked+penalty, freeze), right click marks/unmarks; solved
/// awards PointsLeft tokens and hi-score; timer and visual points.
/// Simplified: sDoofPix sprites not in curated manifest (placeholder shapes/colors),
/// moon/trophy hooks not ported; pointer interpolation approximated.
final class DoofPixScene: FBScene {
    let title = "DoofPix"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 160, height: 144)

static let doofPixPuzzles: [[Bool]] = [
[false,false,true,true,true,false,false,false,false,false,false,true,false,false,false,true,false,false,false,false,false,true,false,false,true,true,true,true,true,false,true,true,false,false,true,true,false,false,false,true,true,true,false,false,true,true,false,false,false,true,true,false,true,true,true,false,false,false,false,true,true,false,false,false,false,false,false,false,true,true,true,true,false,false,false,true,true,true,true,false,true,true,false,false,false,false,false,true,true,false,true,false,false,false,false,false,false,false,true,false],
[false,true,true,true,true,true,false,false,false,false,true,false,false,false,false,false,true,false,false,false,true,false,false,false,false,false,true,false,false,false,true,false,false,false,false,false,true,false,false,false,true,false,false,false,false,false,true,false,false,false,true,false,false,false,false,false,true,false,false,false,true,false,false,false,false,false,true,false,false,false,true,true,true,true,true,true,true,false,false,false,false,false,true,false,true,false,false,false,false,false,false,false,true,true,true,false,false,false,false,false],
[false,false,true,true,true,true,true,false,false,false,false,false,true,true,true,true,true,true,false,false,true,false,false,false,false,true,true,true,false,false,true,false,true,false,false,true,true,true,false,false,false,false,true,false,false,true,true,true,false,false,false,true,false,false,false,true,true,true,false,false,false,true,true,true,true,true,true,true,false,false,false,false,true,true,true,true,true,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false],
[true,false,false,true,false,false,true,false,false,true,true,false,false,true,false,false,true,false,false,true,true,true,true,true,true,true,true,true,true,true,false,false,false,false,false,false,false,false,false,false,true,true,true,true,true,true,true,true,true,true,false,true,false,false,true,false,false,true,false,false,false,true,false,false,true,false,false,true,false,false,false,true,false,false,true,false,false,true,false,false,true,true,true,true,true,true,true,true,true,true,false,false,false,false,false,false,false,false,false,false],
[true,true,true,true,true,true,true,false,true,true,true,false,true,false,false,false,false,true,true,true,true,true,false,true,true,true,true,false,true,false,false,false,true,true,true,false,false,true,false,true,true,false,true,false,true,false,false,true,false,true,true,false,true,true,true,true,true,true,false,true,true,false,true,false,false,false,false,true,false,true,true,true,false,true,false,false,true,false,true,true,true,false,true,false,false,false,false,true,false,true,true,true,false,true,true,true,true,true,true,true],
[true,true,false,true,true,true,true,true,true,true,true,true,true,false,false,false,true,true,true,true,true,false,true,false,false,false,true,false,false,true,true,true,true,false,false,false,true,false,false,true,false,false,false,true,true,true,true,false,false,true,false,false,false,false,false,false,false,false,false,true,false,false,true,false,false,false,false,true,true,true,true,true,true,true,false,false,false,false,false,true,true,true,false,false,false,false,true,false,false,true,true,true,false,false,false,false,true,false,false,false],
[false,false,true,true,true,true,true,true,true,true,false,false,false,true,true,true,true,true,false,true,false,false,true,true,false,true,false,true,true,false,false,true,true,false,true,false,true,true,false,true,true,true,true,true,false,false,false,false,false,false,true,true,true,false,false,true,false,true,false,true,false,true,false,false,true,true,true,true,true,false,false,false,true,false,false,true,true,true,false,false,false,false,false,false,true,false,true,false,false,false,false,true,false,false,false,true,false,false,true,false],
[true,false,false,false,false,false,false,false,false,true,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,true,true,true,true,true,false,false,false,false,true,true,true,false,false,false,true,true,false,false,false,true,true,false,false,true,false,true,true,true,true,true,false,false,false,false,false,false,true,false,true,true,true,false,false,false,false,true,true,true,true,true,false,true,false,true,true,false,true,true,true,true,false,false,true,true,false,false,true,true],
[true,false,false,false,false,true,false,false,false,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,false,false,true,true,true,true,true,true,true,true,false,false,true,true,true,true,true,true,true,true,true,true,true,true,false,false,true,false,false,true,true,true,true,true,false,false,true,false,false,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,false,false,true,false,false,true,true,true,true,true,false,false,true,false,false,true],
[false,true,true,true,true,false,false,false,false,false,true,true,false,true,true,true,false,false,false,false,false,false,false,false,true,true,true,true,false,false,false,false,false,false,true,true,true,true,true,true,true,true,false,true,true,true,true,true,true,false,true,true,true,true,true,true,false,false,false,false,false,true,true,true,true,true,true,false,false,false,false,true,true,true,false,false,false,false,false,false,false,false,true,true,true,true,false,false,false,false,false,false,false,false,false,false,false,false,false,false],
[true,true,true,true,true,true,true,true,true,true,true,false,false,false,false,false,false,false,false,true,true,true,true,true,true,true,true,true,true,true,false,true,false,false,false,false,true,true,true,false,false,true,false,true,true,false,true,true,true,false,false,false,true,true,true,false,false,true,false,false,false,false,true,false,false,false,true,true,false,false,false,false,true,true,false,true,true,false,false,false,false,false,false,true,false,false,true,false,false,false,false,false,false,false,true,true,false,false,false,false],
[true,true,true,true,true,true,true,true,true,true,true,true,false,false,true,true,false,false,true,true,true,true,false,false,true,true,false,false,true,true,false,false,true,true,false,false,true,true,false,false,false,false,true,true,false,false,true,true,false,false,true,true,false,false,true,true,false,false,true,true,true,true,false,false,true,true,false,false,true,true,true,true,true,true,true,true,true,true,true,true,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false],
[false,false,false,false,false,true,false,false,false,false,true,true,true,false,false,true,false,false,false,false,false,false,true,true,false,true,false,false,false,false,false,false,false,true,false,true,true,false,false,true,false,false,false,true,false,false,true,true,true,true,false,false,false,true,false,false,false,false,true,false,false,false,true,true,false,false,false,true,true,false,true,true,true,false,false,false,false,true,false,false,true,false,false,false,false,false,false,true,true,false,true,true,false,false,false,false,false,false,true,false],
[false,false,true,true,false,false,true,true,false,false,false,true,false,false,true,true,false,false,true,false,true,true,true,true,true,true,true,true,true,true,true,false,false,false,true,true,false,false,false,true,true,true,true,true,true,true,true,true,true,true,true,false,false,false,true,true,false,false,false,true,true,false,false,false,true,true,false,false,false,true,true,false,false,false,true,true,false,false,false,true,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false],
[false,false,false,true,false,false,true,false,false,false,false,false,false,true,false,false,true,false,false,false,false,true,true,true,true,true,true,true,true,false,false,true,true,true,true,true,true,true,true,false,false,true,false,true,true,false,true,false,true,false,false,true,false,true,false,false,false,false,true,false,false,true,false,false,false,false,false,false,true,false,true,true,true,true,true,true,true,true,true,true,true,false,false,false,false,false,false,false,false,true,false,false,false,false,false,false,false,false,false,false],
[false,false,true,true,true,false,false,false,false,false,false,false,true,true,true,false,false,false,false,false,false,false,true,true,true,true,false,false,false,false,false,false,true,true,true,true,true,false,false,false,false,false,false,false,true,false,true,false,false,false,true,true,true,true,true,true,true,false,false,false,false,true,true,false,true,true,true,false,false,false,false,false,false,false,false,false,true,false,false,false,false,false,false,false,false,false,true,false,false,false,false,false,false,false,false,true,true,false,false,false],
[true,true,true,true,true,true,true,true,true,true,true,true,false,false,false,false,false,true,true,true,true,false,false,true,true,true,false,false,false,false,true,false,true,true,true,true,true,false,false,false,true,false,true,true,true,true,true,false,true,true,true,false,false,true,true,true,false,true,true,true,true,true,false,false,true,true,false,true,true,false,true,false,false,false,true,true,true,false,false,false,false,false,true,true,true,true,true,true,true,true,false,true,true,false,true,true,false,true,true,false],
[false,false,false,false,false,false,true,true,false,false,false,false,false,false,false,true,true,true,true,false,false,false,true,true,true,true,false,true,false,false,false,true,true,true,true,true,false,true,false,false,false,true,true,true,true,false,true,false,true,false,false,true,true,true,true,false,true,false,true,false,false,true,true,true,true,false,true,false,true,false,false,false,true,true,false,false,true,false,true,false,false,false,false,true,true,false,true,false,true,false,true,true,true,true,true,false,true,false,true,false],
[true,true,true,true,true,true,true,true,false,false,true,true,true,true,true,true,true,true,false,false,true,true,true,true,true,true,true,true,false,false,false,false,false,true,true,false,false,false,false,false,false,false,false,true,true,false,false,false,false,false,true,true,true,true,true,true,true,true,false,false,false,true,true,true,true,true,true,false,false,false,false,true,true,true,true,true,true,false,false,false,false,true,true,false,false,true,true,false,false,false,false,false,false,false,false,false,false,false,false,false],
[true,true,true,true,true,true,true,true,true,true,true,true,false,false,false,true,true,true,true,true,true,true,false,false,false,false,false,false,true,true,true,true,false,false,false,true,true,true,true,true,true,false,false,false,false,false,false,true,true,true,true,false,false,false,true,true,true,true,true,false,true,false,false,false,false,false,false,false,false,true,true,false,false,false,false,true,false,false,true,true,false,false,false,true,false,true,true,true,true,true,false,false,false,true,false,false,false,true,true,true],
[false,true,false,false,false,false,false,false,false,false,false,true,false,false,false,false,false,false,false,false,false,true,true,true,true,true,true,true,true,true,true,false,false,false,false,false,false,false,false,false,true,false,true,true,true,true,true,true,true,false,true,true,false,true,false,false,false,true,false,true,false,true,false,true,false,false,false,true,false,false,false,true,false,false,false,false,false,false,false,false,false,true,false,true,true,true,true,true,false,false,false,true,false,false,false,false,false,false,false,false],
[true,true,true,true,true,true,true,true,true,false,true,false,true,false,true,false,true,false,true,false,true,false,true,false,true,false,true,false,true,true,true,false,true,false,true,false,true,false,true,true,true,false,true,false,true,false,true,false,true,true,true,false,true,false,true,false,true,false,true,true,true,false,true,false,true,false,true,false,true,false,true,true,true,true,true,true,true,true,true,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false],
[false,false,false,true,true,true,true,false,false,false,false,false,true,true,true,true,true,true,false,false,false,false,true,true,true,true,true,true,false,false,false,true,true,false,false,false,false,true,true,false,false,true,true,true,false,false,true,true,true,false,true,true,false,false,false,false,false,false,true,true,false,true,true,true,true,true,true,true,true,false,true,true,false,false,false,false,false,false,true,true,true,false,false,false,true,true,false,false,false,true,true,false,false,false,false,false,false,false,false,true],
[false,false,false,true,false,false,false,false,false,false,false,false,true,false,true,false,false,false,false,false,false,false,false,true,false,false,false,false,false,false,false,true,true,true,true,true,false,false,false,false,true,false,false,false,false,false,true,false,false,false,true,false,true,false,true,false,true,false,false,false,true,false,true,false,true,false,true,false,false,false,true,false,false,false,false,false,true,false,false,false,false,true,true,true,true,true,false,false,false,false,false,true,true,true,true,true,false,false,false,false],
[true,true,true,true,true,true,true,false,false,true,true,false,false,false,false,false,false,false,true,true,true,true,false,false,true,true,false,false,false,true,true,true,false,false,true,true,false,false,false,true,true,true,false,false,true,false,false,false,false,true,true,true,false,false,false,false,true,false,false,true,true,true,false,false,false,true,true,false,false,true,true,true,false,false,true,true,true,false,false,true,true,false,false,false,false,false,false,false,true,true,true,true,false,false,true,true,true,true,true,true],
[true,true,true,true,true,true,true,true,false,false,true,false,false,false,false,false,false,true,false,false,true,true,true,true,true,true,true,true,false,false,true,true,false,true,false,false,true,true,false,false,true,true,true,false,false,true,true,true,false,false,true,true,false,false,true,true,true,true,false,false,true,true,true,true,true,true,true,true,false,false,true,false,false,false,false,false,false,true,false,false,true,true,true,true,true,true,true,true,false,false,true,false,false,false,false,false,false,true,false,false],
[true,true,true,true,true,true,true,true,true,false,true,false,false,false,false,false,false,false,true,true,true,false,true,true,true,true,true,true,false,true,true,false,true,false,false,false,false,true,false,true,true,false,true,false,false,false,false,true,false,true,true,false,true,false,false,false,false,true,false,true,true,false,true,true,true,true,true,true,false,true,true,true,false,false,false,false,false,false,true,true,false,true,false,false,false,false,false,false,true,false,false,true,true,true,true,true,true,true,true,false],
[true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,false,false,true,true,false,false,true,true,true,false,false,false,true,true,false,false,false,true,true,false,false,true,true,true,true,false,false,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,false,true,true,false,false,true,true,false,true,true,false,false,false,false,false,false,false,false,true],
[true,false,false,false,false,false,false,false,false,true,true,false,false,true,false,false,true,false,false,true,true,true,false,false,false,false,false,false,true,true,true,true,false,false,false,false,false,false,true,true,true,true,true,false,false,false,false,true,true,true,true,true,false,true,true,true,true,false,true,true,true,true,false,true,true,true,true,false,true,true,true,true,true,false,false,false,false,true,true,true,true,true,true,false,true,true,false,true,true,true,false,false,false,false,false,false,false,false,false,false],
[false,false,true,true,false,false,false,true,true,false,false,true,true,false,false,false,true,true,false,false,true,true,true,true,true,true,true,true,true,true,true,true,false,false,true,true,false,false,true,true,true,false,false,false,false,false,false,false,false,true,true,false,false,true,false,false,true,false,false,true,true,true,false,false,false,false,false,false,true,true,true,true,true,true,true,true,true,true,true,true,false,false,true,true,false,false,false,true,true,false,false,true,true,false,false,false,true,true,false,false],
[false,true,false,false,true,true,false,false,true,false,true,true,true,false,true,true,false,true,true,true,true,true,true,true,true,true,true,true,true,true,false,true,true,true,true,true,true,true,true,false,false,false,true,false,true,true,false,true,false,false,false,true,true,true,false,false,true,true,true,false,false,true,true,true,true,true,true,true,true,false,false,true,false,false,false,false,false,false,true,false,false,true,true,false,false,false,false,true,true,false,false,false,true,true,true,true,true,true,false,false],
[false,false,false,true,true,false,false,true,false,false,false,false,true,true,true,true,true,true,true,false,false,false,true,false,false,false,false,false,false,false,false,false,true,false,false,false,false,false,false,false,false,false,true,false,true,false,false,false,true,false,false,false,true,false,false,false,false,false,false,false,false,false,true,true,false,false,false,false,true,false,false,false,false,true,true,true,true,true,true,false,false,true,true,true,false,false,true,true,false,false,true,false,false,true,true,false,false,true,true,false],
[true,false,false,false,true,true,false,false,false,true,true,false,false,false,false,true,false,false,false,true,true,true,false,false,false,true,false,false,true,true,true,false,true,false,false,true,true,true,false,true,true,false,true,true,true,true,true,true,false,true,true,false,true,false,true,true,false,true,false,true,true,false,true,true,true,true,true,true,false,true,true,false,true,true,true,true,true,true,true,true,true,false,false,false,true,false,true,false,true,true,true,true,false,false,false,false,false,false,false,true],
[false,true,true,true,false,true,true,true,false,false,true,true,false,true,true,false,false,true,false,false,true,false,false,true,true,false,false,true,false,false,false,false,false,false,true,false,false,true,false,false,true,false,false,true,false,true,true,false,false,false,true,false,false,true,false,true,false,false,false,false,true,false,false,true,true,true,true,true,true,true,false,false,false,false,false,true,true,false,false,false,true,true,false,false,false,false,true,true,false,true,true,true,false,false,false,true,true,false,false,false],
[true,true,true,true,true,true,true,true,true,true,true,true,false,false,false,false,false,false,true,true,true,false,false,false,false,false,false,false,false,true,true,false,true,true,false,false,true,true,false,true,true,true,true,true,false,false,true,true,true,true,true,true,false,false,false,false,false,false,true,true,true,true,true,false,true,true,false,true,true,true,true,false,true,true,true,true,true,true,false,true,true,false,false,true,true,true,true,false,false,true,true,true,false,false,true,true,false,false,true,true],
[true,true,true,true,true,true,true,true,true,true,true,true,true,true,false,false,false,true,false,true,false,false,true,true,true,true,false,false,true,true,false,false,true,false,true,true,true,false,false,true,true,false,true,true,true,false,true,true,false,true,true,true,false,false,false,true,true,true,false,true,true,true,true,false,false,true,false,true,true,true,true,false,true,true,false,true,true,true,true,true,true,false,false,true,true,false,false,false,true,true,true,true,true,true,true,true,false,false,true,true],
[true,true,true,true,false,false,true,true,true,true,false,false,false,true,true,true,true,false,false,false,false,false,false,false,true,true,false,false,false,false,true,false,true,true,true,true,true,true,false,true,true,true,false,false,false,false,false,false,true,true,false,true,false,true,false,false,true,false,true,false,true,true,false,false,false,false,false,false,true,true,false,true,true,false,true,true,false,true,true,false,true,true,false,false,false,false,false,false,true,true,true,true,true,false,false,false,false,true,true,true],
[false,true,false,true,true,true,true,true,false,true,false,false,true,true,false,false,true,true,true,true,false,false,true,false,false,false,false,false,false,true,false,false,false,false,false,false,false,false,true,true,true,true,true,false,false,true,true,true,false,true,true,false,true,false,false,true,false,true,true,true,true,true,true,false,false,true,true,true,true,true,true,false,true,false,true,true,true,false,true,false,true,false,true,true,true,true,true,true,false,true,true,true,true,true,true,true,true,false,true,false],
[false,false,true,true,true,true,false,false,false,false,false,true,false,false,false,true,true,true,false,false,true,false,false,false,false,true,false,false,true,false,true,false,true,true,false,true,true,false,true,false,true,false,true,true,false,true,true,false,true,false,true,false,false,false,false,false,true,false,true,true,true,true,true,true,false,false,true,true,true,true,true,false,true,true,true,true,true,true,true,false,true,true,false,true,true,true,true,false,true,false,true,true,true,false,false,true,false,true,true,true],
[true,true,true,true,false,true,true,false,true,true,true,false,false,true,true,true,true,true,true,false,true,false,false,true,false,false,false,false,true,false,false,true,true,false,true,false,false,true,false,true,false,false,true,false,true,false,false,true,false,true,false,true,false,true,true,false,false,false,false,false,false,true,false,false,false,false,false,true,true,false,false,true,false,false,false,false,false,true,true,true,false,false,true,false,false,true,true,true,false,true,false,false,false,true,true,true,true,false,true,true],
[false,true,true,true,true,true,true,true,false,true,false,false,true,true,true,true,true,false,false,true,false,false,false,true,true,true,false,false,false,true,false,false,false,false,false,false,false,false,false,true,false,false,false,true,false,false,false,true,false,true,false,false,false,true,false,false,false,true,false,true,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,true,true,false,false,false,false,false,true,true,true,false,false,false,false,false,false,false,false,false,false],
[false,false,true,true,true,true,true,false,false,false,false,true,true,false,true,false,true,false,false,false,true,true,false,false,false,false,true,false,false,false,true,false,false,false,false,true,true,false,false,false,true,true,true,true,true,true,false,false,false,false,false,false,true,true,false,false,true,false,false,false,false,true,true,true,false,false,true,true,false,false,false,true,true,false,false,false,true,false,true,false,false,true,false,true,false,true,true,false,true,false,false,true,false,true,false,true,false,false,true,false],
[true,true,true,false,false,false,false,false,true,true,true,true,false,false,false,false,false,false,false,true,true,false,false,false,true,true,true,false,false,false,true,false,false,false,true,true,true,false,true,false,true,false,false,false,false,false,false,false,true,false,true,false,false,true,true,false,true,false,false,false,true,false,true,true,true,true,true,true,false,false,false,true,false,true,true,true,true,true,true,true,false,false,true,false,true,false,true,false,true,true,false,false,false,true,false,false,false,false,true,true],
[false,false,false,true,true,true,true,false,false,false,false,true,false,true,true,true,true,false,true,false,true,false,true,true,true,true,true,true,false,true,true,true,true,true,true,true,true,true,true,true,true,true,false,false,true,true,false,false,true,true,true,true,false,false,true,true,false,false,true,true,true,true,true,true,false,false,true,true,true,true,false,true,true,true,true,true,true,true,true,false,false,false,true,true,true,true,true,true,false,false,false,false,false,true,true,true,true,false,false,false],
[true,true,false,false,false,false,false,false,true,true,true,true,true,false,false,false,false,true,true,true,true,true,true,false,false,false,false,true,true,true,true,true,true,true,false,false,true,true,true,true,false,true,true,true,false,false,true,true,true,false,false,false,true,true,true,true,true,true,false,false,false,false,true,true,true,true,true,true,false,false,false,false,true,false,true,true,false,true,false,false,false,true,true,true,false,false,true,true,true,false,false,true,false,true,true,true,true,false,true,false],
[true,true,true,false,false,true,true,true,false,false,true,false,false,false,false,false,false,true,true,true,true,true,true,true,false,true,false,false,false,false,true,true,true,false,false,true,true,true,true,true,true,false,true,false,false,false,false,false,true,true,false,false,false,false,false,false,false,false,true,true,true,false,false,false,false,false,false,true,true,false,true,true,true,false,false,false,false,true,true,false,true,true,true,true,false,false,true,false,true,false,true,true,true,true,true,false,true,false,true,true],
[true,true,true,true,true,true,true,true,true,true,true,false,false,true,true,true,false,true,true,true,true,false,false,true,true,true,true,false,true,true,false,true,true,true,false,true,true,false,true,true,false,false,true,true,false,false,false,false,false,true,false,false,false,false,false,false,false,false,false,true,false,false,false,false,true,true,true,true,true,false,false,false,true,true,true,true,false,true,true,true,false,true,true,true,true,false,false,true,false,false,true,true,false,true,true,true,true,false,false,true],
[false,false,true,true,true,true,true,true,false,false,false,false,true,true,true,true,true,true,false,false,false,false,true,true,true,true,true,true,false,false,false,false,false,true,true,true,true,false,false,false,false,false,true,false,true,true,false,true,false,false,false,true,false,true,true,true,true,false,true,false,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,false,false,true,true,false,false,true,true,false,false,false,false,false,false,false,false,false,false,false,false],
[true,true,true,true,true,true,true,true,true,true,true,true,true,true,true,false,false,false,true,true,true,true,true,false,true,true,true,true,true,false,true,true,false,true,false,false,false,false,false,true,true,true,true,false,true,true,false,true,true,false,true,true,true,false,true,false,false,false,true,false,true,false,true,false,false,false,true,false,false,false,false,true,false,true,false,true,false,true,false,true,false,true,true,true,true,true,true,true,true,true,false,false,true,false,false,true,false,true,false,false],
[false,false,true,true,true,true,true,true,true,true,true,true,true,false,false,false,false,false,false,true,true,false,true,false,false,true,false,false,true,false,false,false,true,true,false,false,true,true,true,true,false,false,false,true,true,true,false,false,false,true,true,true,true,true,false,true,true,false,true,true,false,false,true,true,false,false,false,false,false,false,false,false,false,true,true,true,true,true,false,false,true,false,false,false,true,false,false,true,false,false,false,true,true,true,true,false,true,false,false,false]
]

    private let puzzleNames = ["Doofas", "Popsicle", "Flan", "Broom Closet", "D-C0 9", "Animdude", "The Tearing", "Fun Fungal", "Fart Hotel", "Bunny", "Pizza", "Wall Pattern", "Balloons", "Gift Box", "Cake", "Purple Guy", "Mike", "Shadow Marionette", "Crying Child", "Old Man Consequences", "Mike Shmidt", "Battery", "Snowcone", "Cupcake", "Deathcoin", "Arcade Machine", "Cartridge", "Freddy Head Interior", "Retina Burner", "Occupied Vent", "Freddy", "Endoskeleton", "Withered Bonnie", "Mangle", "Marionette", "Phantom BB", "Plushtrap", "Lolbit Sticker", "Ennard", "Helpy", "Candy", "Origami Cat", "Blank", "Popgoes", "Black Rabbit", "Morse the Mole", "Ignited Freddy", "Endo C Mouth", "Creation", "Shrimp"]

    private var initializeRunFlag = true
    private var horizontalClues: [[Int]] = Array(repeating: [0], count: 10)
    private var verticalClues: [[Int]] = Array(repeating: [0], count: 10)
    private var lastTile = -1
    private var mistakeFreeze: Double = 0
    private var tileStates: [Int] = Array(repeating: 0, count: 100) // 0 empty,1 chiseled,2 marked/wrong
    private var answer: [Bool] = Array(repeating: false, count: 100)
    private var solutionImg = 0
    private var mouseX: CGFloat = 0
    private var mouseY: CGFloat = 0
    private var pointsLeft = 60
    private var visualPoints = 60
    private var winFrames: Double = 0
    private var waitForClick = true
    private var markMode = 0
    private var timer: Double = 0
    private var paused = false
    private var pointerDown = false
    private var pointerRight = false
    private var pointerPos = CGPoint.zero

    func update(_ dt: TimeInterval) {
        if initializeRunFlag { initialize() }
        let active = winFrames == 0
        if !waitForClick && active && !paused {
            timer += dt
        }
        if mistakeFreeze > 0 {
            mistakeFreeze -= dt
            if mistakeFreeze < 0 { mistakeFreeze = 0 }
        }
        if winFrames > 0 {
            winFrames -= dt
            if winFrames <= 0 { initializeRunFlag = true; return }
        }
        // 2.2.3 DoofPix_Draw_0: pointer interpolation (clamp 4px per step) and tile processing.
        var steps = 0
        repeat {
            mouseX += max(-4, min(4, pointerPos.x - mouseX))
            mouseY += max(-4, min(4, pointerPos.y - mouseY))
            if pointerDown && mistakeFreeze <= 0 && active && !paused {
                applyPointerAtCurrentPosition()
            }
            steps += 1
            if steps > 64 { mouseX = pointerPos.x; mouseY = pointerPos.y; break }
        } while hypot(pointerPos.x - mouseX, pointerPos.y - mouseY) > 0.5

        let pointChange = pointsLeft == visualPoints ? 0 : (pointsLeft > visualPoints ? 1 : -1)
        if abs(pointChange) > 0 && (Int(visualPoints) % 2 != 0) { FBAudio.shared.playSFX("sfxTick") }
        visualPoints += pointChange
    }

    func suspend() { paused = true; pointerDown = false; pointerRight = false }
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .menu, .systemPause:
            paused.toggle()
            if paused { pointerDown = false; pointerRight = false }
        case .primary, .left:
            if paused { paused = false; return }
            markMode = 0
            pointerDown = true; pointerRight = false
        case .secondary, .right, .extra:
            if paused { paused = false; return }
            // Toggle mark mode for touch play (simplified; GML uses mouse right button).
            markMode = markMode == 0 ? 1 : 0
        case .pointer(let raw, let phase):
            let p = FBRenderer.logicalPoint(raw, logical: surface, in: viewport)
            pointerPos = p
            if phase == .began {
                if paused { paused = false; return }
                pointerDown = true
                pointerRight = false
            } else if phase == .moved {
                // keep pointerDown state; interpolation handled in update()
            } else {
                pointerDown = false
                pointerRight = false
                lastTile = -1
            }
        default:
            break
        }
    }

    private func applyPointerAtCurrentPosition() {
        for x in 0..<10 {
            for y in 0..<10 {
                let tileX = CGFloat(72 + (8 * x))
                let tileY = CGFloat(56 + (8 * y))
                if mouseX >= tileX && mouseX < tileX + 8 && mouseY >= tileY && mouseY < tileY + 8 {
                    handleTile(idx: x + (y * 10), x: x, y: y)
                }
            }
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let r = FBRenderer.fitRect(logical: surface, in: bounds)
        let s = r.width / surface.width
        if initializeRunFlag { initialize() }

        let active = winFrames == 0
        FBRenderer.fill(UIColor(red: 224/255, green: 248/255, blue: 208/255, alpha: 1), rect: r, context: context)

        FBRenderer.text(formatAsTimer(timer), at: CGPoint(x: r.origin.x + 68*s, y: r.origin.y + 36*s), size: 7*s, color: UIColor(red: 0, green: 47/255, blue: 51/255, alpha: 1), align: .right, context: context)
        FBRenderer.text("\(Int(round(Double(visualPoints))))", at: CGPoint(x: r.origin.x + 68*s, y: r.origin.y + 44*s), size: 7*s, color: UIColor(red: 0, green: 47/255, blue: 51/255, alpha: 1), align: .right, context: context)

        for row in 0..<10 {
            let clues = horizontalClues[row]
            for i in 0..<clues.count {
                let cx = r.origin.x + CGFloat(24 + (8 * (i + (5 - clues.count)))) * s
                let cy = r.origin.y + CGFloat(56 + (8 * row)) * s
                FBRenderer.text("\(clues[i])", at: CGPoint(x: cx, y: cy), size: 6*s, color: .black, context: context)
            }
        }
        for col in 0..<10 {
            let clues = verticalClues[col]
            for i in 0..<clues.count {
                let cx = r.origin.x + CGFloat(72 + (8 * col)) * s
                let cy = r.origin.y + CGFloat(8 + (8 * (i + (5 - clues.count)))) * s
                FBRenderer.text("\(clues[i])", at: CGPoint(x: cx, y: cy), size: 6*s, color: .black, context: context)
            }
        }

        for x in 0..<10 {
            for y in 0..<10 {
                let tileX = CGFloat(72 + (8 * x))
                let tileY = CGFloat(56 + (8 * y))
                let idx = x + (y * 10)
                let rect = CGRect(x: r.origin.x + tileX*s, y: r.origin.y + tileY*s, width: 8*s, height: 8*s)
                let state = tileStates[idx]
                let col: UIColor = state == 1 ? UIColor(red: 0, green: 47/255, blue: 51/255, alpha: 1) : (state == 2 ? UIColor(red: 160/255, green: 160/255, blue: 160/255, alpha: 1) : UIColor.white)
                FBRenderer.fill(col, rect: rect, context: context)
                FBRenderer.stroke(.black, rect: rect, width: 0.5, context: context)
                if idx == lastTile && mistakeFreeze > 0 && Int(floor(mistakeFreeze * 10)) % 2 != 0 {
                    FBRenderer.fill(UIColor(red: 0, green: 47/255, blue: 51/255, alpha: 0.5), rect: rect, context: context)
                }
            }
        }

        // Cursor (visual aid)
        let cursorRect = CGRect(x: r.origin.x + (mouseX - 1)*s, y: r.origin.y + (mouseY - 1)*s, width: 3*s, height: 3*s)
        FBRenderer.fill(UIColor.black.withAlphaComponent(0.25), rect: cursorRect, context: context)

        if waitForClick {
            FBRenderer.text("CLICK\nANY\nTILE\nTO\nSTART", at: CGPoint(x: r.origin.x + 81*s, y: r.origin.y + 65*s), size: 6*s, color: UIColor(red: 0, green: 47/255, blue: 51/255, alpha: 1), context: context)
        }
        if markMode == 1 {
            FBRenderer.text("MARK", at: CGPoint(x: r.origin.x + 8*s, y: r.origin.y + 134*s), size: 6*s, color: UIColor(red: 136/255, green: 0, blue: 0, alpha: 1), context: context)
        }
        if winFrames > 0 {
            if !(Int(floor(winFrames * 10)) % 2 != 0 && winFrames > 2.5) {
                drawSolution(origin: r.origin, scale: s, context: context)
            }
            let name = puzzleNames[solutionImg]
            FBRenderer.fill(UIColor(red: 0, green: 47/255, blue: 51/255, alpha: 1), rect: CGRect(x: r.origin.x + 7*s, y: r.origin.y + 7*s, width: 146*s, height: 14*s), context: context)
            FBRenderer.text(name, at: CGPoint(x: r.origin.x + 8*s, y: r.origin.y + 9*s), size: 6*s, color: UIColor(red: 224/255, green: 248/255, blue: 208/255, alpha: 1), context: context)
        }
    }

    private func handleTile(idx: Int, x: Int, y: Int) {
        let marking = pointerRight || markMode == 1
        if pointerDown && !marking {
            if lastTile != idx && tileStates[idx] == 0 {
                FBAudio.shared.playSFX("sfxBitCrunch")
                if waitForClick {
                    waitForClick = false
                    for rowX in 0..<10 {
                        let t = rowX + (y * 10)
                        tileStates[t] = answer[t] ? 1 : 2
                    }
                    for colY in 0..<10 {
                        let t = x + (colY * 10)
                        tileStates[t] = answer[t] ? 1 : 2
                    }
                } else {
                    tileStates[idx] = 1
                    if tileStates[idx] != (answer[idx] ? 1 : 0) {
                        mistakeFreeze = 1
                        tileStates[idx] = 2
                        FBAudio.shared.playSFX("sfxBitPunish")
                        pointsLeft = max(pointsLeft - 10, 5)
                    }
                    if checkIfSolved() { win() }
                }
                lastTile = idx
            }
        } else if pointerDown && marking && tileStates[idx] != 1 && !waitForClick {
            if lastTile == idx { return }
            if tileStates[idx] != 2 {
                FBAudio.shared.playSFX("sfxBitPlace")
                tileStates[idx] = 2
            } else {
                FBAudio.shared.playSFX("sfxBitPlace")
                tileStates[idx] = 0
            }
            lastTile = idx
            if pointerRight && markMode == 0 { pointerDown = false } // consume one-shot right action
        }
    }

    private func win() {
        let state = FBGameState.shared
        state.tokens += pointsLeft
        state.addTokensPerMinigame(id: 13, amount: pointsLeft)
        if state.hiScores[13] < pointsLeft { state.setRunHiScore(id: 13, value: pointsLeft) }
        let overall = state.records.hiScoresOverall.count > 13 ? state.records.hiScoresOverall[13] : 0
        if pointsLeft > overall { state.setOverallHiScore(id: 13, value: pointsLeft) }
        winFrames = 3
    }

    private func drawSolution(origin: CGPoint, scale s: CGFloat, context: CGContext) {
        let sol = Self.doofPixPuzzles[solutionImg]
        for y in 0..<10 {
            for x in 0..<10 {
                if sol[y*10 + x] {
                    FBRenderer.fill(UIColor(red: 0, green: 47/255, blue: 51/255, alpha: 1), rect: CGRect(x: origin.x + CGFloat(72 + x*8)*s, y: origin.y + CGFloat(56 + y*8)*s, width: 8*s, height: 8*s), context: context)
                }
            }
        }
    }

    private func initialize() {
        horizontalClues = []
        verticalClues = []
        lastTile = -1
        mistakeFreeze = 0
        tileStates = Array(repeating: 0, count: 100)
        answer = Array(repeating: false, count: 100)
        solutionImg = Int.random(in: 0..<Self.doofPixPuzzles.count)
        answer = Self.doofPixPuzzles[solutionImg]
        mouseX = 0; mouseY = 0
        pointerPos = .zero
        pointsLeft = 60
        visualPoints = 60
        winFrames = 0
        waitForClick = true
        markMode = 0
        timer = 0
        paused = false
        initializeRunFlag = false
        pointerDown = false; pointerRight = false
        computeClues()
    }

    private func computeClues() {
        for row in 0..<10 {
            var clues: [Int] = []
            var streak = 0
            for i in 0...10 {
                let filled = i < 10 ? answer[i + row*10] : false
                if filled { streak += 1 }
                else if streak > 0 { clues.append(streak); streak = 0 }
            }
            horizontalClues.append(clues.isEmpty ? [0] : clues)
        }
        for col in 0..<10 {
            var clues: [Int] = []
            var streak = 0
            for i in 0...10 {
                let filled = i < 10 ? answer[col + i*10] : false
                if filled { streak += 1 }
                else if streak > 0 { clues.append(streak); streak = 0 }
            }
            verticalClues.append(clues.isEmpty ? [0] : clues)
        }
    }

    private func checkIfSolved() -> Bool {
        for t in 0..<100 {
            let state = (tileStates[t] == 2) ? 0 : tileStates[t]
            let ans = answer[t] ? 1 : 0
            if state != ans { return false }
        }
        return true
    }

    private func formatAsTimer(_ t: Double) -> String {
        let total = Int(floor(max(0, t)))
        let m = total / 60
        let sec = total % 60
        return String(format: "%d:%02d", m, sec)
    }
}
