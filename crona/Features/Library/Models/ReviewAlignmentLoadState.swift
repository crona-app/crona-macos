import Foundation

enum ReviewAlignmentLoadState<Value: Equatable>: Equatable {
    case idle
    case loading
    case loaded(Value)
    case failed(String)
    var value: Value? {
        if case .loaded(let value) = self { return value }
        return nil
    }
    var error: String? {
        if case .failed(let message) = self { return message }
        return nil
    }
}
