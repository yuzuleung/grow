import Foundation

@main
struct MimoGreetingTests {
    @MainActor static func main() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int) -> Date {
            calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
        }
        let empty = GrowthWorld()
        func context(_ day: Int, _ hour: Int) -> MimoGreetingProvider.Context {
            .init(date: date(2026, 12, day, hour), world: empty, calendar: calendar)
        }
        precondition(MimoGreetingData.all.count == 100)
        precondition(Set(MimoGreetingData.all.map(\.id)).count == 100)
        for greeting in MimoGreetingData.all {
            let display = MimoGreetingData.displayText(for: greeting)
            precondition(display.replacingOccurrences(of: "\n", with: "") == greeting.text)
            precondition(display.split(separator: "\n").count <= 2)
        }
        let saturdayMorning = context(5, 9)
        precondition(saturdayMorning.categories.first == .saturday)
        precondition(MimoGreetingProvider.eligible(.saturday, context: saturdayMorning).contains { $0.text == "素敵な土曜日を！今日のプランは？" })
        precondition(MimoGreetingData.displayText(for: "週末、どこか行きたい場所はある？") == "週末、どこか\n行きたい場所はある？")
        let saturdayEvening = context(5, 20)
        precondition(!MimoGreetingProvider.eligible(.saturday, context: saturdayEvening).contains { $0.text == "素敵な土曜日を！今日のプランは？" })
        precondition(context(7, 9).categories.first == .monday)
        precondition(!context(11, 11).categories.contains(.friday))
        precondition(context(11, 15).categories.first == .friday)
        precondition(context(6, 9).categories.first == .sunday)
        let monthStart = context(1, 9), monthEnd = context(31, 20)
        precondition(monthStart.categories.first == .monthBoundary && monthEnd.categories.first == .monthBoundary)
        precondition(MimoGreetingProvider.eligible(.monthBoundary, context: monthStart).allSatisfy { $0.monthDay == 1 })
        precondition(MimoGreetingProvider.eligible(.monthBoundary, context: monthEnd).allSatisfy { $0.monthDay == -1 })
        precondition(MimoGreetingProvider.eligible(.morning, context: context(8, 2)).isEmpty)
        precondition(!MimoGreetingProvider.eligible(.general, context: context(8, 2)).isEmpty)
        var world = GrowthWorld()
        let learning = try world.addDomain(name: "学び", style: .learning, date: date(2026, 12, 7, 10))
        _ = try world.confirm(GrowthDraft(domainId: learning, skillName: "React", evidenceText: "Reactを学んだ", occurredAt: date(2026, 12, 7, 12)), date: date(2026, 12, 7, 12))
        let withLearning = MimoGreetingProvider.Context(date: date(2026, 12, 8, 14), world: world, calendar: calendar)
        precondition(withLearning.categories.first == .learning)
        let defaults = UserDefaults(suiteName: "grow.greeting.tests.\(UUID().uuidString)")!
        let provider = MimoGreetingProvider()
        provider.beginVisit(date: date(2026, 12, 8, 14), world: empty, scenario: nil, defaults: defaults)
        precondition(!MimoGreetingProvider.eligible(.welcomeBack, context: context(8, 14)).contains { $0.text == provider.text })
        provider.beginVisit(date: date(2026, 12, 17, 14), world: empty, scenario: nil, defaults: defaults)
        precondition(MimoGreetingProvider.eligible(.welcomeBack, context: .init(date: date(2026, 12, 17, 14), world: empty, calendar: calendar)).contains { $0.text == provider.text })
        let welcome = provider.text
        provider.rotate(date: date(2026, 12, 17, 14), world: empty)
        precondition(provider.text != welcome)
        for _ in 0..<40 {
            let previous = provider.text
            provider.rotate(date: date(2026, 12, 17, 14), world: empty)
            precondition(provider.text != previous && provider.text != welcome)
        }
        precondition(defaults.object(forKey: DemoStorage.key("grow.mimo.lastActive.v1", scenario: .newWorld)) == nil)
        provider.beginVisit(date: date(2026, 12, 17, 14), world: empty, scenario: .newWorld, defaults: defaults)
        precondition(defaults.object(forKey: DemoStorage.key("grow.mimo.lastActive.v1", scenario: .newWorld)) != nil)
        print("PASS: greeting pool, time and date priority, context, rotation and mode isolation")
    }
}
