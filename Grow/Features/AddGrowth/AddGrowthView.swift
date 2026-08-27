import SwiftUI

struct AddGrowthView: View {
    @Binding var path: [GrowRoute]
    @State private var selectedCategory: GrowthCategory = .project
    @State private var note = "第一次用 SwiftUI 做完了一个 iOS prototype。"

    private let columns = [GridItem(.adaptive(minimum: 92), spacing: 10)]

    var body: some View {
        ZStack {
            GrowBackground()

            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("今天有什么新的积累？")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(GrowColors.text)
                    Text("写一句就够了。AI 只负责帮你整理，最终由你确认。")
                        .font(.system(size: 16))
                        .foregroundStyle(GrowColors.secondaryText)
                }

                LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
                    ForEach(GrowthCategory.allCases) { category in
                        Button {
                            selectedCategory = category
                        } label: {
                            SoftChip(title: category.rawValue, isSelected: selectedCategory == category)
                        }
                        .buttonStyle(.plain)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("记录")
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

                GrowButton(title: "让 AI 帮我整理", icon: "wand.and.stars") {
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
