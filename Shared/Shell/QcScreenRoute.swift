import Foundation

/// One navigation value for every product detail. Each list used to register
/// `navigationDestination(for: [String].self)`, so a tap opened nothing or the wrong screen.
struct QcScreenRoute: Hashable {
    var name: String
    var keys: [String]
}
