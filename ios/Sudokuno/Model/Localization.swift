import Foundation

/// Langues proposées dans les réglages. `system` suit la langue de l'appareil.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case fr
    case en
    case nl
    case pt = "pt-PT"
    case zh = "zh-Hans"

    var id: String { rawValue }

    /// Nom de la langue dans cette langue (comme dans les Réglages d'iOS).
    var nativeName: String {
        switch self {
        case .system: L("Langue de l'appareil")
        case .fr: "Français"
        case .en: "English"
        case .nl: "Nederlands"
        case .pt: "Português"
        case .zh: "简体中文"
        }
    }

    static let storageKey = "appLanguage"
}

/// Traductions de l'app. On lit le dossier .lproj de la langue choisie, ce qui permet de changer de langue
/// dans l'app sans la relancer. Les clés sont le texte français (Localizable.xcstrings), mais la langue par défaut
/// est l'anglais : valeurs initiales en anglais, et un texte absent de la langue choisie est cherché en anglais
/// avant de retomber sur la clé française.
enum L10n {
    /// Langue utilisée avant `apply` et en repli d'un texte manquant.
    static let defaultCode = "en"
    /// Traductions anglaises (en.lproj), repli d'un texte absent de la langue choisie.
    static let fallbackBundle: Bundle? = lproj(defaultCode)

    private(set) static var bundle: Bundle = fallbackBundle ?? .main
    private(set) static var locale = Locale(identifier: defaultCode)
    private(set) static var code = defaultCode

    static func apply(_ language: AppLanguage) {
        let resolved = language == .system ? resolveSystem(Locale.preferredLanguages) : language.rawValue
        code = resolved
        locale = Locale(identifier: resolved)
        bundle = lproj(resolved) ?? .main
    }

    /// Première langue gérée parmi les langues préférées de l'appareil ; sinon l'anglais.
    static func resolveSystem(_ preferredLanguages: [String]) -> String {
        preferredLanguages.lazy.compactMap { supported(Locale(identifier: $0).language.languageCode?.identifier) }.first ?? defaultCode
    }

    static func supported(_ language: String?) -> String? {
        switch language {
        case "fr": "fr"
        case "en": "en"
        case "nl": "nl"
        case "pt": "pt-PT"
        case "zh": "zh-Hans"
        default: nil
        }
    }

    static func applyStored() {
        let raw = UserDefaults.standard.string(forKey: AppLanguage.storageKey) ?? AppLanguage.system.rawValue
        apply(AppLanguage(rawValue: raw) ?? .system)
    }

    private static func lproj(_ code: String) -> Bundle? {
        Bundle.main.path(forResource: code, ofType: "lproj").flatMap { Bundle(path: $0) }
    }

    /// Texte de `key` dans la langue choisie, avec la locale qui sert à le formater (règle de pluriel comprise).
    static func lookup(_ key: String) -> (text: String, locale: Locale) {
        lookup(key, bundle: bundle, code: code, fallback: fallbackBundle)
    }

    /// Langue choisie, puis anglais (sauf en français, dont la clé est déjà le texte), puis la clé française.
    static func lookup(_ key: String, bundle: Bundle, code: String, fallback: Bundle?) -> (text: String, locale: Locale) {
        let missing = "\u{1}sudokuno-missing\u{1}"
        let text = bundle.localizedString(forKey: key, value: missing, table: nil)
        if text != missing { return (text, Locale(identifier: code)) }
        if code != "fr", let fallback {
            let english = fallback.localizedString(forKey: key, value: missing, table: nil)
            if english != missing { return (english, Locale(identifier: defaultCode)) }
        }
        return (key, Locale(identifier: "fr"))
    }
}

/// Texte traduit.
func L(_ key: String) -> String {
    L10n.lookup(key).text
}

/// Texte traduit avec paramètres (et règles de pluriel du catalogue, celles de la langue du texte trouvé).
func L(_ key: String, _ args: any CVarArg...) -> String {
    let found = L10n.lookup(key)
    return String(format: found.text, locale: found.locale, arguments: args)
}
