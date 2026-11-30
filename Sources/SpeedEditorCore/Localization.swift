import Foundation

/// Looks up a user-facing text. The English text is the key; translations live in the app bundle's
/// `<language>.lproj/Localizable.strings`. Without a translation the English text is shown.
public func L(_ english: String) -> String {
    NSLocalizedString(english, tableName: nil, bundle: .main, value: english, comment: "")
}

/// Same as `L`, with `%@` / `%d` placeholders filled in.
public func LF(_ english: String, _ args: CVarArg...) -> String {
    String(format: L(english), arguments: args)
}
