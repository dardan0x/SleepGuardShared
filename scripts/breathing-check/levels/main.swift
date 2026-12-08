import Foundation

// 16-bit 48 kHz mono audio on stdin; one BreathingLevelMeter level per 50 ms
// on stdout.
let frames = 2400
var meter = BreathingLevelMeter(sampleRate: 48000)
var output = ""
while true {
  var data = Data()
  while data.count < frames * 2 {
    let more = FileHandle.standardInput.readData(ofLength: frames * 2 - data.count)
    if more.isEmpty { break }
    data.append(more)
  }
  guard data.count == frames * 2 else { break }
  let samples = data.withUnsafeBytes { $0.bindMemory(to: Int16.self).map { Float(Int16(littleEndian: $0)) / 32768 } }
  output += String(format: "%.1f\n", samples.withUnsafeBufferPointer { meter.level(of: $0) })
}
print(output, terminator: "")
