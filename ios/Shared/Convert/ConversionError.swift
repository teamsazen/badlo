import Foundation

enum ConversionError: LocalizedError, Equatable {
    case noKey, keyRejected, noCredits, offline, busy, declined, incomplete, textChanged
    case service(String)

    var errorDescription: String? {
        switch self {
        case .noKey: String(localized: "Open Badlo and add your Claude API key first.")
        case .keyRejected: String(localized: "Claude did not accept the API key. Check it in Badlo.")
        case .noCredits: String(localized: "Your Claude API credits are used up.")
        case .offline: String(localized: "No internet connection. Your text was not changed.")
        case .busy: String(localized: "Claude is busy. Try again in a moment.")
        case .declined: String(localized: "Claude declined this message. Your text was not changed.")
        case .incomplete: String(localized: "The reply was cut off. Your text was not changed.")
        case .textChanged: String(localized: "The text changed while converting. Try again.")
        case .service(let reason): reason
        }
    }
}
