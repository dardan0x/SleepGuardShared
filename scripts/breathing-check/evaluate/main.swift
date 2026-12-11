import Foundation

// Usage: evaluate <folder> tune|check. See check-breathing-pauses.sh.

struct Index: Decodable {
  struct Night: Decodable {
    let events: [[Double]]
    let asleep: [[Double]]
    let ahi: Double
  }

  let nights: [String: Night]
  let groups: [String: [String]]
}

/// A pause is right when at least half of it lies in marked events.
func isRight(_ start: Double, _ end: Double, _ events: [[Double]]) -> Bool {
  events.reduce(0) { $0 + max(0, min(end, $1[1]) - max(start, $1[0])) } >= (end - start) / 2
}

/// Spearman's, with ties at their middle rank.
func rankCorrelation(_ x: [Double], _ y: [Double]) -> Double {
  func ranks(_ v: [Double]) -> [Double] {
    let ranks = v.map { a in Double(v.count { $0 < a }) + Double(v.count { $0 == a } - 1) / 2 }
    let mean = ranks.reduce(0, +) / Double(v.count)
    return ranks.map { $0 - mean }
  }
  let (a, b) = (ranks(x), ranks(y))
  let spread = (a.reduce(0) { $0 + $1 * $1 } * b.reduce(0) { $0 + $1 * $1 }).squareRoot()
  return spread > 0 ? zip(a, b).reduce(0) { $0 + $1.0 * $1.1 } / spread : 0
}

struct Patient {
  var found = 0, right = 0, chance = 0.0, marked = 0, caught = 0
  var heardShare = 0.0, foundRate = 0.0, markedRate = 0.0
}

let folder = CommandLine.arguments[1]
let group = CommandLine.arguments[2]
let index = try JSONDecoder().decode(Index.self, from: Data(contentsOf: URL(fileURLWithPath: "\(folder)/nights.json")))
var patients: [Patient] = []

for id in index.groups[group] ?? [] {
  guard let night = index.nights[id] else { continue }
  let levels = try String(contentsOfFile: "\(folder)/\(id).levels", encoding: .utf8).split(separator: "\n").compactMap { Double($0) }
  let length = Double(levels.count) * 0.05
  var finder = BreathingPauseFinder()
  for (index, level) in levels.enumerated() {
    finder.add(level: level, at: Double(index) * 0.05)
  }
  let result = finder.result
  var patient = Patient()
  patient.found = result.pauses.count
  patient.right = result.pauses.count { isRight($0.start, $0.end, night.events) }
  // The same pauses at other times: what guessing would score.
  let shifts = 60
  for shift in 1...shifts {
    for pause in result.pauses {
      let start = (pause.start + length * Double(shift) / Double(shifts + 1)).truncatingRemainder(dividingBy: length)
      if isRight(start, start + pause.duration, night.events) { patient.chance += 1 / Double(shifts) }
    }
  }
  patient.marked = night.events.count
  patient.caught = night.events.count { event in
    result.pauses.contains { min($0.end, event[1]) - max($0.start, event[0]) >= (event[1] - event[0]) / 2 }
  }
  let heard = result.heard.reduce(0) { $0 + $1.duration }
  patient.heardShare = heard / length
  patient.foundRate = heard > 300 ? Double(patient.found) / heard * 3600 : 0
  patient.markedRate = Double(patient.marked) / max(300, night.asleep.reduce(0) { $0 + $1[1] - $1[0] }) * 3600
  patients.append(patient)
  print(String(
    format: "%@  marked/h %3.0f  found/h heard %3.0f  heard %3.0f%%  found %3d  right %3d  by chance %4.1f",
    String(id.prefix(8)), patient.markedRate, patient.foundRate, patient.heardShare * 100, patient.found, patient.right, patient.chance))
}

let found = Double(max(1, patients.reduce(0) { $0 + $1.found }))
let right = Double(patients.reduce(0) { $0 + $1.right }) / found
let chance = patients.reduce(0) { $0 + $1.chance } / found
let caught = Double(patients.reduce(0) { $0 + $1.caught }) / Double(max(1, patients.reduce(0) { $0 + $1.marked }))
let correlation = rankCorrelation(patients.map(\.foundRate), patients.map(\.markedRate))
print(String(
  format: "\n%@, %d patients: %.0f pauses, %.0f%% right (chance %.0f%%), %.0f%% of events caught, rank correlation %.2f",
  group, patients.count, found, right * 100, chance * 100, caught * 100, correlation))

// What a yes/no answer would do, at every limit.
print("\nPatients heard at least a quarter of the time: pauses/h limit → share over it")
let audible = patients.filter { $0.heardShare >= 0.25 }
for limit in [5.0, 10, 15, 20, 30] {
  func share(_ group: [Patient]) -> String { "\(group.count { $0.foundRate >= limit }) of \(group.count)" }
  print("  \(Int(limit)): marked under 15/h \(share(audible.filter { $0.markedRate < 15 })), 15/h or more \(share(audible.filter { $0.markedRate >= 15 }))")
}
let passes = right >= 0.7 && correlation >= 0.6
print("\n\(passes ? "PASSES" : "MISSES") the bar")
exit(passes ? 0 : 1)
