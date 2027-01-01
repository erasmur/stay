import Foundation

func seconds(_ text: String) -> TimeInterval? {
  let units: [Character: Double] = ["s": 1, "m": 60, "h": 3600]
  let unit = text.last.flatMap { units[$0] }
  guard let count = Double(unit == nil ? text : String(text.dropLast())),
    count > 0, count.isFinite
  else { return nil }
  return count * (unit ?? 60)
}
