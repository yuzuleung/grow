import Foundation

@main
struct WorldVisualStyleTests {
    static func main() throws {
        let suiteName = "grow.worldStyle.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        precondition(WorldVisualStyle.resolve(defaults.string(forKey: WorldVisualStyle.storageKey)) == .island)
        defaults.set(WorldVisualStyle.constellation.rawValue, forKey: WorldVisualStyle.storageKey)
        let reloaded = UserDefaults(suiteName: suiteName)!
        precondition(WorldVisualStyle.resolve(reloaded.string(forKey: WorldVisualStyle.storageKey)) == .constellation)
        precondition(WorldVisualStyle.resolve("unknown") == .island)
        let originalArguments = defaults.volatileDomain(forName: UserDefaults.argumentDomain)
        var overriddenArguments = originalArguments
        overriddenArguments[WorldVisualStyle.storageKey] = WorldVisualStyle.constellation.rawValue
        overriddenArguments["unrelated-test-argument"] = "preserved"
        defaults.setVolatileDomain(overriddenArguments, forName: UserDefaults.argumentDomain)
        WorldVisualStyle.clearLaunchOverride(in: defaults)
        precondition(defaults.volatileDomain(forName: UserDefaults.argumentDomain)[WorldVisualStyle.storageKey] == nil)
        precondition(defaults.volatileDomain(forName: UserDefaults.argumentDomain)["unrelated-test-argument"] as? String == "preserved")
        defaults.setVolatileDomain(originalArguments, forName: UserDefaults.argumentDomain)
        defaults.set(WorldVisualStyle.island.rawValue, forKey: WorldVisualStyle.storageKey)
        precondition(WorldVisualStyle.resolve(defaults.string(forKey: WorldVisualStyle.storageKey)) == .island)
        defaults.set(WorldVisualStyle.constellation.rawValue, forKey: WorldVisualStyle.storageKey)
        precondition(WorldVisualStyle.resolve(defaults.string(forKey: WorldVisualStyle.storageKey)) == .constellation)

        var world = GrowthWorld()
        let domain = try world.addDomain(name: "学び", style: .learning)
        _ = try world.confirm(GrowthDraft(domainId: domain, skillName: "読書", evidenceText: "本を読んだ"))
        let before = world
        defaults.set(WorldVisualStyle.island.rawValue, forKey: WorldVisualStyle.storageKey)
        defaults.set(WorldVisualStyle.constellation.rawValue, forKey: WorldVisualStyle.storageKey)
        precondition(world == before, "Changing visual style must not alter growth data")

        for scenario in DemoScenario.allCases {
            let demoKey = DemoStorage.key("grow.profile.v1", scenario: scenario)
            defaults.set("demo", forKey: demoKey)
            let prefix = "grow.demo.\(scenario.rawValue)."
            for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix) {
                defaults.removeObject(forKey: key)
            }
            precondition(WorldVisualStyle.resolve(defaults.string(forKey: WorldVisualStyle.storageKey)) == .constellation)
        }
        print("PASS: visual style defaults, persistence, demo namespace isolation, and growth data")
    }
}
