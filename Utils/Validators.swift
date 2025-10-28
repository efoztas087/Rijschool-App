import Foundation

enum Validators {
    static func isValidEmail(_ email: String) -> Bool {
        let pattern = #"^\S+@\S+\.\S+$"#
        return email.range(of: pattern, options: .regularExpression) != nil
    }

    static func isValidPassword(_ pwd: String) -> Bool {
        guard pwd.count >= 8 else { return false }
        return pwd.range(of: #".*\d+.*"#, options: .regularExpression) != nil
    }
}
