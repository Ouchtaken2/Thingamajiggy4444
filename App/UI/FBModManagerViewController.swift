import UIKit

/// Native mod list. Mirrors the useful part of a mod-manager UI: per-mod
/// enable/disable, priority ordering, required-file status and clear notices
/// for patch formats the native port cannot apply.
final class FBModManagerViewController: UITableViewController {

    private let reuseIdentifier = "FBModCell"

    private var mods: [FBModDescriptor] {
        FBModManager.shared.mods
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Mods"
        view.backgroundColor = UIColor(white: 0.07, alpha: 1)
        tableView.rowHeight = 64

        let refresh = UIBarButtonItem(
            barButtonSystemItem: .refresh,
            target: self,
            action: #selector(refreshMods)
        )
        navigationItem.rightBarButtonItems = [editButtonItem, refresh]
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        FBModManager.shared.reload()
        FBAssets.shared.clearCache()
        tableView.reloadData()
    }

    // MARK: Table data

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        mods.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: reuseIdentifier)
            ?? UITableViewCell(style: .subtitle, reuseIdentifier: reuseIdentifier)
        let mod = mods[indexPath.row]

        cell.textLabel?.text = mod.name
        cell.textLabel?.textColor = .white

        var detail = "\(mod.kind.label) · \(mod.source)"
        if let target = mod.targetAnimatronicID {
            detail += " · " + FBModManager.shared.animatronicName(target)
        }
        if !mod.overrideKeys.isEmpty {
            detail += " · \(mod.overrideKeys.count) override\(mod.overrideKeys.count == 1 ? "" : "s")"
        }
        if !mod.missingFiles.isEmpty {
            detail += " · Missing: \(mod.missingFiles.prefix(2).joined(separator: ", "))"
        }
        if !mod.warnings.isEmpty {
            detail += " · \(mod.warnings.count) warning\(mod.warnings.count == 1 ? "" : "s")"
        }
        cell.detailTextLabel?.text = detail
        cell.detailTextLabel?.textColor = UIColor(white: 0.65, alpha: 1)

        if let thumbnail = mod.thumbnailURL, let image = UIImage(contentsOfFile: thumbnail.path) {
            cell.imageView?.image = image
        } else {
            cell.imageView?.image = Self.placeholder(label: "?")
        }

        let toggle = UISwitch()
        toggle.isOn = FBModManager.shared.isEnabled(mod.id)
        toggle.isEnabled = mod.kind != .unsupported
        toggle.tag = indexPath.row
        toggle.addTarget(self, action: #selector(toggleMod(_:)), for: .valueChanged)
        cell.accessoryView = toggle
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let mod = mods[indexPath.row]

        var lines = [
            "Folder: \(mod.relativePath)",
            "Type: \(mod.kind.label)",
            "Priority: \(indexPath.row + 1)",
            "Overrides: \(mod.overrideKeys.isEmpty ? "none" : mod.overrideKeys.joined(separator: ", "))"
        ]
        if let skin = mod.skin {
            lines.append("Name: \(skin.displayName)")
            if let mechanic = skin.mechanic { lines.append("Mechanic: \(mechanic)") }
            if let description = skin.description { lines.append("Description: \(description)") }
        }
        if !mod.missingFiles.isEmpty {
            lines.append("Missing files: \(mod.missingFiles.joined(separator: ", "))")
        }
        lines.append(contentsOf: mod.warnings)

        let alert = UIAlertController(
            title: mod.name,
            message: lines.joined(separator: "\n\n"),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Close", style: .cancel))
        present(alert, animated: true)
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        "Put extracted Simple FB3 Manager mods in Documents/FB3Mods/skins, " +
        "/offices or /addons with the Files app, then tap Refresh. " +
        "Bundled mods live in Assets/Mods. data.win and xdelta patches are " +
        "ignored because this native port does not run GameMaker data files."
    }

    // MARK: Reordering

    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        true
    }

    override func tableView(_ tableView: UITableView, editingStyleForRowAt indexPath: IndexPath) -> UITableViewCell.EditingStyle {
        .none
    }

    override func tableView(_ tableView: UITableView, shouldIndentWhileEditingRowAt indexPath: IndexPath) -> Bool {
        false
    }

    override func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool {
        indexPath.row < mods.count
    }

    override func tableView(_ tableView: UITableView, moveRowAt source: IndexPath, to destination: IndexPath) {
        guard source.row < mods.count else { return }
        let id = mods[source.row].id
        FBModManager.shared.move(id: id, to: destination.row)
        tableView.reloadData()
    }

    // MARK: Actions

    @objc private func refreshMods() {
        FBModManager.shared.reload()
        FBAssets.shared.clearCache()
        tableView.reloadData()
    }

    @objc private func toggleMod(_ sender: UISwitch) {
        guard sender.tag < mods.count else { return }
        let mod = mods[sender.tag]
        FBModManager.shared.setEnabled(mod.id, sender.isOn)
        tableView.reloadRows(at: [IndexPath(row: sender.tag, section: 0)], with: .none)
    }

    // MARK: Helpers

    private static func placeholder(label: String) -> UIImage {
        let size = CGSize(width: 40, height: 40)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            UIColor(white: 0.18, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            UIColor(white: 0.5, alpha: 1).setStroke()
            context.stroke(CGRect(origin: .zero, size: size).insetBy(dx: 0.5, dy: 0.5))
            NSString(string: label).draw(
                at: CGPoint(x: 15, y: 10),
                withAttributes: [
                    .font: UIFont.boldSystemFont(ofSize: 18),
                    .foregroundColor: UIColor(white: 0.75, alpha: 1)
                ]
            )
        }
    }
}
