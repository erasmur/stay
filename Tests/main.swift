import Foundation

var failed = false
func check<T: Equatable>(_ name: String, _ got: T, _ want: T) {
  if got != want { failed = true }
  print(got == want ? "ok  " : "FAIL", name, got == want ? "" : "got \(got), want \(want)")
}
func spin(_ time: TimeInterval) { RunLoop.current.run(until: Date().addingTimeInterval(time)) }

check(
  "apps and a length", options(["WezTerm", "Obsidian", "25"]),
  Options(apps: ["WezTerm", "Obsidian"], length: 1500, actions: [.back]))
check("no length", options(["Safari"]), Options(apps: ["Safari"], actions: [.back]))
check("a name with a digit", options(["1Password"]), Options(apps: ["1Password"], actions: [.back]))
check(
  "else in order, grace",
  options(["--else=back", "--else=blackout 5s", "--grace=3s", "--else=hide", "Safari", "90s"]),
  Options(
    apps: ["Safari"], length: 90, grace: 3, actions: [.back, .command("blackout 5s"), .hide]))
for wrong in [[], ["25"], ["--else=", "Safari"], ["--grace=soon", "Safari"], ["--help"]] {
  check("refused \(wrong)", options(wrong), nil)
}

let term = App(id: "term", name: "Term", pid: 1)
let notes = App(id: "notes", name: "Notes", pid: 2)
let chat = App(id: "chat", name: "Chat", pid: 3)
let web = App(id: "web", name: "Web", pid: 4)

var left: [String] = []
var watch = Watch(allowed: ["term", "notes"], grace: 0) { left.append($0.name) }
check("home before any use", watch.home, "term")
watch.front(chat)
check("unlisted", left, ["Chat"])
watch.front(notes)
watch.front(web)
check("home is the last listed", watch.home, "notes")
check("listed is left alone", left, ["Chat", "Web"])

left = []
watch = Watch(allowed: ["term"], grace: 0.4) { left.append($0.name) }
watch.front(chat)
spin(0.1)
check("nothing within the grace", left, [])
watch.front(term)
spin(0.5)
check("going back cancels", left, [])
watch.front(chat)
spin(0.25)
watch.front(web)
spin(0.25)
check("hopping does not restart it", left, ["Web"])

exit(failed ? 1 : 0)
