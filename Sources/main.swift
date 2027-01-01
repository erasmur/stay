// Keeps the front app within a list.
import AppKit
import Carbon.HIToolbox

let usage = """
  stay [--else=<what>]... [--grace=<length>] <app>... [length]
  stay off

    <app>     name or bundle id of an app that may be in front
    length    30 (minutes), 90s or 2h; without it until `stay off`
    --else    what happens when another app comes to the front: back (to the last
              listed one, default), hide, or a shell command ($STAY_APP is the
              app). Repeatable, run in order
    --grace   how long another app may stay before that happens

  ctrl+option+cmd+escape ends it too

  """

func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data(message.utf8))
  exit(64)
}

let off = Notification.Name("dev.stay.off")
let me = String(getpid())

// a new stay replaces the running one
func stopRunning() {
  DistributedNotificationCenter.default().postNotificationName(
    off, object: me, userInfo: nil, deliverImmediately: true)
}

func bundleID(_ app: String) -> String? {
  let workspace = NSWorkspace.shared
  if let url = workspace.urlForApplication(withBundleIdentifier: app) {
    return Bundle(url: url)?.bundleIdentifier
  }
  let wanted = app.lowercased()
  let running = workspace.runningApplications.first {
    $0.activationPolicy == .regular && $0.localizedName?.lowercased() == wanted
  }
  if let id = running?.bundleIdentifier { return id }
  let folders = [
    "/Applications", "/Applications/Utilities", "/System/Applications",
    "/System/Applications/Utilities", "/System/Library/CoreServices",
    NSHomeDirectory() + "/Applications",
  ]
  for folder in folders {
    let files = (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []
    if let file = files.first(where: { $0.lowercased() == wanted + ".app" }) {
      return Bundle(path: "\(folder)/\(file)")?.bundleIdentifier
    }
  }
  return nil
}

func process(_ path: String, _ arguments: [String], _ environment: [String: String] = [:])
  -> Process?
{
  let process = Process()
  process.executableURL = URL(fileURLWithPath: path)
  process.arguments = arguments
  process.environment = ProcessInfo.processInfo.environment.merging(environment) { $1 }
  do { try process.run() } catch {
    FileHandle.standardError.write(Data("stay: \(error.localizedDescription)\n".utf8))
    return nil
  }
  return process
}

final class Stay: NSObject, NSApplicationDelegate {
  private let options: Options
  private let allowed: [String]
  private var watch: Watch!
  private var commands: [String: Process] = [:]

  init(_ options: Options, allowed: [String]) {
    self.options = options
    self.allowed = allowed
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    watch = Watch(allowed: allowed, grace: options.grace) { [unowned self] in self.leave($0) }
    DistributedNotificationCenter.default().addObserver(
      self, selector: #selector(stop), name: off, object: nil,
      suspensionBehavior: .deliverImmediately)
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(activated),
      name: NSWorkspace.didActivateApplicationNotification, object: nil)
    quitOnChord()
    if let length = options.length {
      DispatchQueue.main.asyncAfter(wallDeadline: .now() + length) { exit(0) }
    }
    if let app = NSWorkspace.shared.frontmostApplication { front(app) }
  }

  @objc private func stop(_ notification: Notification) {
    if notification.object as? String != me { exit(0) }
  }

  @objc private func activated(_ notification: Notification) {
    let key = NSWorkspace.applicationUserInfoKey
    if let app = notification.userInfo?[key] as? NSRunningApplication { front(app) }
  }

  // panels, password prompts and overlays are no Dock apps and stay usable
  private func front(_ app: NSRunningApplication) {
    guard app.activationPolicy == .regular else { return }
    watch.front(
      App(
        id: app.bundleIdentifier ?? "", name: app.localizedName ?? "",
        pid: app.processIdentifier))
  }

  private func leave(_ app: App) {
    for action in options.actions {
      switch action {
      case .back:
        // activate() from a background tool can be refused since macOS 14
        process("/usr/bin/open", ["-b", watch.home])?.waitUntilExit()
      case .hide:
        NSRunningApplication(processIdentifier: app.pid)?.hide()
      case .command(let command):
        if commands[command]?.isRunning == true { continue }
        commands[command] = process("/bin/sh", ["-c", command], ["STAY_APP": app.name])
      }
    }
  }

  private func quitOnChord() {
    var pressed = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in exit(0) }, 1, &pressed, nil, nil)
    var hotKey: EventHotKeyRef?
    let status = RegisterEventHotKey(
      UInt32(kVK_Escape), UInt32(controlKey | optionKey | cmdKey),
      EventHotKeyID(signature: OSType(0x7374_6179), id: 1), GetApplicationEventTarget(), 0, &hotKey)
    if status != noErr {
      FileHandle.standardError.write(
        Data("stay: ctrl+option+cmd+escape is taken, end with `stay off`\n".utf8))
    }
  }
}

let arguments = Array(CommandLine.arguments.dropFirst())
if arguments == ["off"] {
  stopRunning()
  exit(0)
}
guard let parsed = options(arguments) else { fail(usage) }
let allowed = parsed.apps.map { app in
  guard let id = bundleID(app) else { fail("stay: no app called \(app)\n") }
  return id
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
stopRunning()
let stay = Stay(parsed, allowed: allowed)
app.delegate = stay
app.run()
