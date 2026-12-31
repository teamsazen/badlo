import Foundation

enum ConversionError: LocalizedError, Equatable {
    case noKey, keyRejected, noCredits, offline, busy, declined, incomplete, textChanged
    case service(String)

    var errorDescription: String? {
        switch self {
        case .noKey: String(localized: "Open Badlo and add your API key first.")
        case .keyRejected: String(localized: "The API key was not accepted. Check it in Badlo.")
        case .noCredits: String(localized: "Your API credits are used up.")
        case .offline: String(localized: "No internet connection. Your text was not changed.")
        case .busy: String(localized: "The AI is busy. Try again in a moment.")
        case .declined: String(localized: "The AI declined this message. Your text was not changed.")
        case .incomplete: String(localized: "The reply was cut off. Your text was not changed.")
        case .textChanged: String(localized: "The text changed while converting. Try again.")
        case .service(let reason): reason
        }
    }
}
