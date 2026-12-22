import Foundation
let dir = "/w"
let args = CommandLine.arguments
let cities = Place.read(try! String(contentsOfFile: args[1], encoding: .utf8)), bin = try! Data(contentsOf: URL(fileURLWithPath: args[2]))
let iso = ISO8601DateFormatter()
for id in ["erbil","soran","ranya","mecca","istanbul","london","stockholm","berlin","newyork","sydney","cairo","tehran","diyarbakir","damascus","paris","jakarta"] {
  let c = cities.first { $0.id == id }!
  for day in ["2026-12-22T09:00:00Z","2027-03-28T09:00:00Z","2027-06-21T09:00:00Z"] {
    let f = DateFormatter(); f.dateFormat = "dd HH:mm"; f.timeZone = c.timeZone; f.locale = Locale(identifier: "en_US_POSIX")
    print(id, day.prefix(10), PrayerTimes.times(on: iso.date(from: day)!, at: c, tables: bin).map { f.string(from: $0) }.joined(separator: " | "), Int(c.qibla.rounded()))
  }
}
for (a, b) in [(36.19,44.01),(36.30,44.30),(35.0,40.0),(59.9,10.7)] { print(Place.near(lat: a, lng: b, in: cities)!) }
