import UIKit

/// Native in-game viewer for the persistent FBLog file. Open it from the ⚙
/// menu, or with a two-finger double-tap when the overlay is hidden.
final class FBErrorLogViewController: UIViewController {

    private let textView = UITextView()
    private let toolbar = UIToolbar()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Error Log"
        view.backgroundColor = UIColor(white: 0.06, alpha: 1)
        configureTextView()
        configureToolbar()
        reload()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reload()
    }

    // MARK: Layout

    private func configureTextView() {
        textView.translatesAutoresizingMaskIntoConstraints = false
        textView.isEditable = false
        textView.isSelectable = true
        textView.backgroundColor = .black
        textView.textColor = UIColor(white: 0.88, alpha: 1)
        textView.font = UIFont(name: "Menlo", size: 12)
            ?? UIFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        textView.autocapitalizationType = .none
        textView.autocorrectionType = .no
        textView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        textView.indicatorStyle = .white
        view.addSubview(textView)

        NSLayoutConstraint.activate([
            textView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            textView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            textView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            textView.bottomAnchor.constraint(equalTo: toolbar.topAnchor)
        ])
    }

    private func configureToolbar() {
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        toolbar.barStyle = .black
        toolbar.isTranslucent = false
        view.addSubview(toolbar)

        let copy = UIBarButtonItem(title: "Copy", style: .plain,
                                   target: self, action: #selector(copyLog))
        let share = UIBarButtonItem(barButtonSystemItem: .action,
                                    target: self, action: #selector(shareLog))
        let clear = UIBarButtonItem(title: "Clear", style: .plain,
                                    target: self, action: #selector(clearLog))
        let done = UIBarButtonItem(barButtonSystemItem: .done,
                                   target: self, action: #selector(close))
        toolbar.items = [copy, share, clear, .flexibleSpace(), done]

        NSLayoutConstraint.activate([
            toolbar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            toolbar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            toolbar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            toolbar.heightAnchor.constraint(equalToConstant: 44)
        ])
    }

    // MARK: Actions

    @objc private func close() {
        dismiss(animated: true)
    }

    @objc private func copyLog() {
        UIPasteboard.general.string = textView.text
        flash("Copied")
    }

    @objc private func shareLog() {
        let url = FBLog.logFileURL
        guard FileManager.default.fileExists(atPath: url.path) else {
            flash("No log file yet")
            return
        }
        let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        activity.popoverPresentationController?.sourceView = toolbar
        activity.popoverPresentationController?.sourceRect = toolbar.bounds
        present(activity, animated: true)
    }

    @objc private func clearLog() {
        let sheet = UIAlertController(title: "Clear the log?", message: nil,
                                      preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: "Clear", style: .destructive) { [weak self] _ in
            FBLog.clear()
            self?.reload()
        })
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        sheet.popoverPresentationController?.sourceView = toolbar
        sheet.popoverPresentationController?.sourceRect = toolbar.bounds
        present(sheet, animated: true)
    }

    // MARK: Helpers

    private func reload() {
        let text = FBLog.recentEntries()
        textView.text = text.isEmpty
            ? "No log entries yet. Errors and warnings will appear here as the game runs."
            : text
        textView.scrollRangeToVisible(NSRange(location: textView.text.count, length: 0))
    }

    private func flash(_ message: String) {
        let alert = UIAlertController(title: message, message: nil, preferredStyle: .alert)
        present(alert, animated: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            alert.dismiss(animated: true)
        }
    }
}
