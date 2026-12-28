import Foundation

/// A value from Info.plist or the Xcode project: text, true/false, a number, a list or a dictionary.
public enum SettingValue: Codable, Equatable, Sendable {
    case string(String)
    case bool(Bool)
    case number(Double)
    case array([SettingValue])
    case dictionary([String: SettingValue])

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode([String: SettingValue].self) {
            self = .dictionary(value)
        } else if let value = try? container.decode([SettingValue].self) {
            self = .array(value)
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else {
            self = .string("(unsupported value)")  // dates and raw data: no check needs them
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let value): try container.encode(value)
        case .bool(let value): try container.encode(value)
        case .number(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .dictionary(let value): try container.encode(value)
        }
    }

    public var stringValue: String? {
        if case .string(let value) = self { value } else { nil }
    }

    /// Also understands YES/NO, which is how Xcode build settings write booleans.
    public var boolValue: Bool? {
        switch self {
        case .bool(let value): value
        case .string("YES"), .string("true"): true
        case .string("NO"), .string("false"): false
        default: nil
        }
    }

    public var arrayValue: [SettingValue]? {
        if case .array(let value) = self { value } else { nil }
    }

    public var dictionaryValue: [String: SettingValue]? {
        if case .dictionary(let value) = self { value } else { nil }
    }
}
