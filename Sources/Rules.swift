import Foundation

enum Else: Equatable {
  case back, hide
  case command(String)
}

struct Options: Equatable {
  var apps: [String] = []
  var length: TimeInterval?
  var grace: TimeInterval = 0
  var actions: [Else] = []
}

func options(_ arguments: [String]) -> Options? {
  var options = Options()
  for argument in arguments {
    if argument.hasPrefix("--else=") {
      switch String(argument.dropFirst("--else=".count)) {
      case "": return nil
      case "back": options.actions.append(.back)
      case "hide": options.actions.append(.hide)
      case let command: options.actions.append(.command(command))
      }
    } else if argument.hasPrefix("--grace=") {
      guard let grace = seconds(String(argument.dropFirst("--grace=".count))) else { return nil }
      options.grace = grace
    } else if argument.hasPrefix("-") {
      return nil
    } else {
      options.apps.append(argument)
    }
  }
  if let length = options.apps.last.flatMap(seconds) {
    options.length = length
    options.apps.removeLast()
  }
  if options.actions.isEmpty { options.actions = [.back] }
  return options.apps.isEmpty ? nil : options
}

struct App: Equatable {
  let id: String
  let name: String
  let pid: pid_t
}

// told about every app that comes to the front, calls `leave` for one that is not listed
final class Watch {
  private let allowed: [String]
  private let grace: TimeInterval
  private let leave: (App) -> Void
  private var last: String?
  private var other: App?
  private var pending: Timer?

  var home: String { last ?? allowed[0] }

  init(allowed: [String], grace: TimeInterval, leave: @escaping (App) -> Void) {
    self.allowed = allowed
    self.grace = grace
    self.leave = leave
  }

  func front(_ app: App) {
    if allowed.contains(app.id) {
      last = app.id
      pending?.invalidate()
      pending = nil
      return
    }
    other = app
    if grace == 0 { return leave(app) }
    // another unlisted app does not restart the grace, or hopping between two would never end it
    if pending != nil { return }
    pending = Timer.scheduledTimer(withTimeInterval: grace, repeats: false) { [weak self] _ in
      guard let self, let other = self.other else { return }
      self.pending = nil
      self.leave(other)
    }
  }
}
