import SwiftUI

struct AddGrowthView: View {
    @Binding var path: [GrowRoute]
    @State private var selectedCategory: GrowthCategory = .project
    @State private var note = L10n.string("growth.exampleInput")

    private let columns = [GridItem(.adaptive(minimum: 92), spacing: 10)]

    var body: some View {
        ZStack {
            GrowBackground()

            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(L10n.key("add.title"))
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(GrowColors.text)
                    Text(L10n.key("add.subtitle"))
                        .font(.system(size: 16))
                        .foregroundStyle(GrowColors.secondaryText)
                }

                LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
                    ForEach(GrowthCategory.allCases) { category in
                        Button {
                            selectedCategory = category
                        } label: {
                            SoftChip(titleKey: category.rawValue, isSelected: selectedCategory == category)
                        }
                        .buttonStyle(.plain)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text(L10n.key("add.noteLabel"))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(GrowColors.secondaryText)
                    TextEditor(text: $note)
                        .font(.system(size: 18))
                        .foregroundStyle(GrowColors.text)
                        .scrollContentBackground(.hidden)
                        .padding(14)
                        .frame(minHeight: 170)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.white.opacity(0.08))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.14)))
                        )
                }

                Spacer()

                GrowButton(titleKey: "add.organizeWithAI", icon: "wand.and.stars") {
                    path.append(.extraction(note, selectedCategory))
                }
            }
            .padding(22)
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("Add Growth") {
    GrowPreviewHost { path in
        AddGrowthView(path: path)
    }
}
