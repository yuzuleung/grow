import Foundation

struct GrowthRecord: Identifiable, Hashable {
    let id: String
    let skillID: String
    let date: Date
    let title: String
    let category: GrowthCategory
    let note: String
}
