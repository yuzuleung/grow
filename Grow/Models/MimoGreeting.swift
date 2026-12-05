import Foundation
import Combine

enum MimoGreetingCategory: String {
    case morning, daytime, evening, monday, friday, saturday, sunday
    case learning, reflection, welcomeBack, general, monthBoundary
}

enum MimoGreetingPeriod { case morning, daytime, evening, lateNight }

struct MimoGreeting: Identifiable {
    let id: String
    let category: MimoGreetingCategory
    let text: String
    let periods: Set<MimoGreetingPeriod>
    let monthDay: Int?
}

enum MimoGreetingData {
    static let all: [MimoGreeting] = [
        MimoGreeting(id: "morning-01", category: .morning, text: "おはよう！今日は何をしようか？", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "morning-02", category: .morning, text: "おはよう。どんな一日にしたい？", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "morning-03", category: .morning, text: "今日の楽しみは何かある？", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "morning-04", category: .morning, text: "今日はどんな一日になるかな？", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "morning-05", category: .morning, text: "新しい一日、何から始めようか？", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "morning-06", category: .morning, text: "今日は何をしてみたい？", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "morning-07", category: .morning, text: "おはよう！今日のプランは？", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "morning-08", category: .morning, text: "今朝はどんな気分？", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "morning-09", category: .morning, text: "今日は何か楽しみなことある？", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "morning-10", category: .morning, text: "ゆっくり、自分のペースで始めよう。", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "daytime-01", category: .daytime, text: "今日も半分。どんな感じ？", periods: [.daytime], monthDay: nil),
        MimoGreeting(id: "daytime-02", category: .daytime, text: "ちょっとひと息つかない？", periods: [.daytime], monthDay: nil),
        MimoGreeting(id: "daytime-03", category: .daytime, text: "今日は何か面白いことあった？", periods: [.daytime], monthDay: nil),
        MimoGreeting(id: "daytime-04", category: .daytime, text: "今、どんなことを考えてる？", periods: [.daytime], monthDay: nil),
        MimoGreeting(id: "daytime-05", category: .daytime, text: "午後は何をしようか？", periods: [.daytime], monthDay: nil),
        MimoGreeting(id: "daytime-06", category: .daytime, text: "何か新しい発見はあった？", periods: [.daytime], monthDay: nil),
        MimoGreeting(id: "daytime-07", category: .daytime, text: "ちょっとおしゃべりしない？", periods: [.daytime], monthDay: nil),
        MimoGreeting(id: "daytime-08", category: .daytime, text: "気になること、何でも聞いてね。", periods: [.daytime], monthDay: nil),
        MimoGreeting(id: "evening-01", category: .evening, text: "今日もおつかれさま！", periods: [.evening], monthDay: nil),
        MimoGreeting(id: "evening-02", category: .evening, text: "今日はどんなことをやったの？", periods: [.evening], monthDay: nil),
        MimoGreeting(id: "evening-03", category: .evening, text: "今日のこと、少し聞かせて。", periods: [.evening], monthDay: nil),
        MimoGreeting(id: "evening-04", category: .evening, text: "今日は何かいいことあった？", periods: [.evening], monthDay: nil),
        MimoGreeting(id: "evening-05", category: .evening, text: "一緒に今日を振り返ってみる？", periods: [.evening], monthDay: nil),
        MimoGreeting(id: "evening-06", category: .evening, text: "今日、心に残ったことは？", periods: [.evening], monthDay: nil),
        MimoGreeting(id: "evening-07", category: .evening, text: "今日はどんな発見があった？", periods: [.evening], monthDay: nil),
        MimoGreeting(id: "evening-08", category: .evening, text: "明日は何をしてみたい？", periods: [.evening], monthDay: nil),
        MimoGreeting(id: "evening-09", category: .evening, text: "そろそろ、ひと息つこうか。", periods: [.evening], monthDay: nil),
        MimoGreeting(id: "evening-10", category: .evening, text: "眠る前に、少しお話ししない？", periods: [.evening], monthDay: nil),
        MimoGreeting(id: "monday-01", category: .monday, text: "新しい一週間！今週のプランは？", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "monday-02", category: .monday, text: "今週はどんなことをしてみたい？", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "monday-03", category: .monday, text: "月曜日、自分のペースで始めよう。", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "monday-04", category: .monday, text: "今週の楽しみは何かある？", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "monday-05", category: .monday, text: "今週、挑戦してみたいことは？", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "monday-06", category: .monday, text: "新しい一週間、何から始めようか？", periods: [.morning], monthDay: nil),
        MimoGreeting(id: "friday-01", category: .friday, text: "金曜日！週末のプランは？", periods: [.daytime, .evening], monthDay: nil),
        MimoGreeting(id: "friday-02", category: .friday, text: "今週もおつかれさま！", periods: [.daytime, .evening], monthDay: nil),
        MimoGreeting(id: "friday-03", category: .friday, text: "もうすぐ週末。何をしようか？", periods: [.daytime, .evening], monthDay: nil),
        MimoGreeting(id: "friday-04", category: .friday, text: "今週はどんな一週間だった？", periods: [.daytime, .evening], monthDay: nil),
        MimoGreeting(id: "friday-05", category: .friday, text: "週末に楽しみなことはある？", periods: [.daytime, .evening], monthDay: nil),
        MimoGreeting(id: "friday-06", category: .friday, text: "今週の思い出、聞かせて。", periods: [.daytime, .evening], monthDay: nil),
        MimoGreeting(id: "saturday-01", category: .saturday, text: "素敵な土曜日を！今日のプランは？", periods: [.morning, .daytime], monthDay: nil),
        MimoGreeting(id: "saturday-02", category: .saturday, text: "土曜日だね！今日は何をしようか？", periods: [.morning, .daytime], monthDay: nil),
        MimoGreeting(id: "saturday-03", category: .saturday, text: "今日は好きなことを楽しもう。", periods: [.morning, .daytime], monthDay: nil),
        MimoGreeting(id: "saturday-04", category: .saturday, text: "週末、どこか行きたい場所はある？", periods: [.morning, .daytime], monthDay: nil),
        MimoGreeting(id: "saturday-05", category: .saturday, text: "今日は何か新しいことをしてみる？", periods: [.morning, .daytime], monthDay: nil),
        MimoGreeting(id: "saturday-06", category: .saturday, text: "のんびり過ごすのもいいね。", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "saturday-07", category: .saturday, text: "今日はどんな時間を過ごしたい？", periods: [.morning, .daytime], monthDay: nil),
        MimoGreeting(id: "saturday-08", category: .saturday, text: "週末の楽しみ、聞かせて。", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "sunday-01", category: .sunday, text: "素敵な日曜日を！今日は何する？", periods: [.morning, .daytime], monthDay: nil),
        MimoGreeting(id: "sunday-02", category: .sunday, text: "今日はどんなふうに過ごそうか？", periods: [.morning, .daytime], monthDay: nil),
        MimoGreeting(id: "sunday-03", category: .sunday, text: "日曜日、自分の時間を楽しもう。", periods: [.morning, .daytime], monthDay: nil),
        MimoGreeting(id: "sunday-04", category: .sunday, text: "今週、心に残ったことは？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "sunday-05", category: .sunday, text: "来週はどんな一週間にしたい？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "sunday-06", category: .sunday, text: "最近のこと、少し振り返ってみる？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "sunday-07", category: .sunday, text: "今日はゆっくりお話ししない？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "sunday-08", category: .sunday, text: "どんな週末を過ごした？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "learning-01", category: .learning, text: "最近、何か面白いことを学んだ？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "learning-02", category: .learning, text: "今、知りたいことはある？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "learning-03", category: .learning, text: "今日は何を学んでみたい？", periods: [.morning, .daytime], monthDay: nil),
        MimoGreeting(id: "learning-04", category: .learning, text: "気になること、一緒に考えよう。", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "learning-05", category: .learning, text: "最近、夢中になっていることは？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "learning-06", category: .learning, text: "何か新しく始めたいことはある？", periods: [.morning, .daytime], monthDay: nil),
        MimoGreeting(id: "learning-07", category: .learning, text: "学んだこと、少し聞かせて。", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "learning-08", category: .learning, text: "次は何を勉強しようか？", periods: [.morning, .daytime], monthDay: nil),
        MimoGreeting(id: "learning-09", category: .learning, text: "最近の発見を聞かせて。", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "learning-10", category: .learning, text: "一緒に好奇心を広げてみよう。", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "reflection-01", category: .reflection, text: "最近の歩み、一緒に振り返ろう。", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "reflection-02", category: .reflection, text: "最近、どんな変化があった？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "reflection-03", category: .reflection, text: "できるようになったこと、ある？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "reflection-04", category: .reflection, text: "最近の挑戦について聞かせて。", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "reflection-05", category: .reflection, text: "心に残っている経験はある？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "reflection-06", category: .reflection, text: "最近の自分について話してみる？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "reflection-07", category: .reflection, text: "新しい発見、一緒に振り返ろう。", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "reflection-08", category: .reflection, text: "最近、うれしかったことは？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "reflection-09", category: .reflection, text: "これまでの歩みを見てみよう。", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "reflection-10", category: .reflection, text: "次はどんなことに挑戦したい？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "welcomeBack-01", category: .welcomeBack, text: "久しぶり！最近どう？", periods: [.morning, .daytime, .evening, .lateNight], monthDay: nil),
        MimoGreeting(id: "welcomeBack-02", category: .welcomeBack, text: "また会えたね。元気だった？", periods: [.morning, .daytime, .evening, .lateNight], monthDay: nil),
        MimoGreeting(id: "welcomeBack-03", category: .welcomeBack, text: "最近はどんなふうに過ごしてた？", periods: [.morning, .daytime, .evening, .lateNight], monthDay: nil),
        MimoGreeting(id: "welcomeBack-04", category: .welcomeBack, text: "今日は何を話そうか？", periods: [.morning, .daytime, .evening, .lateNight], monthDay: nil),
        MimoGreeting(id: "welcomeBack-05", category: .welcomeBack, text: "ゆっくりお話ししよう。", periods: [.morning, .daytime, .evening, .lateNight], monthDay: nil),
        MimoGreeting(id: "welcomeBack-06", category: .welcomeBack, text: "最近のこと、聞かせて。", periods: [.morning, .daytime, .evening, .lateNight], monthDay: nil),
        MimoGreeting(id: "general-01", category: .general, text: "今日は何を話そうか？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "general-02", category: .general, text: "何でも気軽に話してね。", periods: [.morning, .daytime, .evening, .lateNight], monthDay: nil),
        MimoGreeting(id: "general-03", category: .general, text: "今、気になることはある？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "general-04", category: .general, text: "ちょっとおしゃべりしよう。", periods: [.morning, .daytime, .evening, .lateNight], monthDay: nil),
        MimoGreeting(id: "general-05", category: .general, text: "一緒に考えてみない？", periods: [.morning, .daytime, .evening, .lateNight], monthDay: nil),
        MimoGreeting(id: "general-06", category: .general, text: "最近、何に夢中になってる？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "general-07", category: .general, text: "今日は何か聞きたいことある？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "general-08", category: .general, text: "これから何をしてみたい？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "general-09", category: .general, text: "今、楽しみにしていることは？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "general-10", category: .general, text: "何か相談したいことはある？", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "general-11", category: .general, text: "ふと思いついたこと、聞かせて。", periods: [.morning, .daytime, .evening], monthDay: nil),
        MimoGreeting(id: "general-12", category: .general, text: "どんな話でも聞かせてね。", periods: [.morning, .daytime, .evening, .lateNight], monthDay: nil),
        MimoGreeting(id: "monthBoundary-01", category: .monthBoundary, text: "新しい月！今月のプランは？", periods: [.morning, .daytime, .evening], monthDay: 1),
        MimoGreeting(id: "monthBoundary-02", category: .monthBoundary, text: "今月は何を楽しみたい？", periods: [.morning, .daytime, .evening], monthDay: 1),
        MimoGreeting(id: "monthBoundary-03", category: .monthBoundary, text: "今月、始めてみたいことはある？", periods: [.morning, .daytime, .evening], monthDay: 1),
        MimoGreeting(id: "monthBoundary-04", category: .monthBoundary, text: "今月はどんな一ヶ月だった？", periods: [.morning, .daytime, .evening], monthDay: -1),
        MimoGreeting(id: "monthBoundary-05", category: .monthBoundary, text: "今月の思い出を振り返ってみる？", periods: [.morning, .daytime, .evening], monthDay: -1),
        MimoGreeting(id: "monthBoundary-06", category: .monthBoundary, text: "来月はどんなことをしてみたい？", periods: [.morning, .daytime, .evening], monthDay: -1),
    ]

    // Manual phrase breaks keep Japanese text readable in the fixed-size bubble.
    private static let lineBreaks: [String: String] = [
        "morning-01": "おはよう！今日は\n何をしようか？",
        "morning-02": "おはよう。どんな\n一日にしたい？",
        "morning-03": "今日の楽しみは\n何かある？",
        "morning-04": "今日はどんな\n一日になるかな？",
        "morning-05": "新しい一日、\n何から始めようか？",
        "morning-06": "今日は何を\nしてみたい？",
        "morning-07": "おはよう！\n今日のプランは？",
        "morning-09": "今日は何か\n楽しみなことある？",
        "morning-10": "ゆっくり、\n自分のペースで始めよう。",
        "daytime-01": "今日も半分。\nどんな感じ？",
        "daytime-02": "ちょっと\nひと息つかない？",
        "daytime-03": "今日は何か\n面白いことあった？",
        "daytime-04": "今、どんなことを\n考えてる？",
        "daytime-05": "午後は何を\nしようか？",
        "daytime-06": "何か新しい\n発見はあった？",
        "daytime-07": "ちょっと\nおしゃべりしない？",
        "daytime-08": "気になること、\n何でも聞いてね。",
        "evening-01": "今日も\nおつかれさま！",
        "evening-02": "今日はどんなことを\nやったの？",
        "evening-03": "今日のこと、\n少し聞かせて。",
        "evening-04": "今日は何か\nいいことあった？",
        "evening-05": "一緒に今日を\n振り返ってみる？",
        "evening-06": "今日、\n心に残ったことは？",
        "evening-07": "今日はどんな\n発見があった？",
        "evening-08": "明日は何を\nしてみたい？",
        "evening-09": "そろそろ、\nひと息つこうか。",
        "evening-10": "眠る前に、\n少しお話ししない？",
        "monday-01": "新しい一週間！\n今週のプランは？",
        "monday-02": "今週はどんなことを\nしてみたい？",
        "monday-03": "月曜日、\n自分のペースで始めよう。",
        "monday-04": "今週の楽しみは\n何かある？",
        "monday-05": "今週、挑戦して\nみたいことは？",
        "monday-06": "新しい一週間、\n何から始めようか？",
        "friday-01": "金曜日！\n週末のプランは？",
        "friday-02": "今週も\nおつかれさま！",
        "friday-03": "もうすぐ週末。\n何をしようか？",
        "friday-04": "今週はどんな\n一週間だった？",
        "friday-05": "週末に楽しみな\nことはある？",
        "friday-06": "今週の思い出、\n聞かせて。",
        "saturday-01": "素敵な土曜日を！\n今日のプランは？",
        "saturday-02": "土曜日だね！今日は\n何をしようか？",
        "saturday-03": "今日は好きなことを\n楽しもう。",
        "saturday-04": "週末、どこか\n行きたい場所はある？",
        "saturday-05": "今日は何か新しいことを\nしてみる？",
        "saturday-06": "のんびり過ごすのも\nいいね。",
        "saturday-07": "今日はどんな時間を\n過ごしたい？",
        "saturday-08": "週末の楽しみ、\n聞かせて。",
        "sunday-01": "素敵な日曜日を！\n今日は何する？",
        "sunday-02": "今日はどんなふうに\n過ごそうか？",
        "sunday-03": "日曜日、自分の時間を\n楽しもう。",
        "sunday-04": "今週、\n心に残ったことは？",
        "sunday-05": "来週はどんな\n一週間にしたい？",
        "sunday-06": "最近のこと、少し\n振り返ってみる？",
        "sunday-07": "今日はゆっくり\nお話ししない？",
        "sunday-08": "どんな週末を\n過ごした？",
        "learning-01": "最近、何か面白いことを\n学んだ？",
        "learning-02": "今、知りたいことは\nある？",
        "learning-03": "今日は何を\n学んでみたい？",
        "learning-04": "気になること、\n一緒に考えよう。",
        "learning-05": "最近、夢中に\nなっていることは？",
        "learning-06": "何か新しく始めたい\nことはある？",
        "learning-07": "学んだこと、\n少し聞かせて。",
        "learning-08": "次は何を\n勉強しようか？",
        "learning-09": "最近の発見を\n聞かせて。",
        "learning-10": "一緒に好奇心を\n広げてみよう。",
        "reflection-01": "最近の歩み、\n一緒に振り返ろう。",
        "reflection-02": "最近、どんな\n変化があった？",
        "reflection-03": "できるように\nなったこと、ある？",
        "reflection-04": "最近の挑戦について\n聞かせて。",
        "reflection-05": "心に残っている\n経験はある？",
        "reflection-06": "最近の自分について\n話してみる？",
        "reflection-07": "新しい発見、\n一緒に振り返ろう。",
        "reflection-08": "最近、うれしかった\nことは？",
        "reflection-09": "これまでの歩みを\n見てみよう。",
        "reflection-10": "次はどんなことに\n挑戦したい？",
        "welcomeBack-01": "久しぶり！\n最近どう？",
        "welcomeBack-02": "また会えたね。\n元気だった？",
        "welcomeBack-03": "最近はどんなふうに\n過ごしてた？",
        "welcomeBack-04": "今日は何を\n話そうか？",
        "welcomeBack-05": "ゆっくり\nお話ししよう。",
        "welcomeBack-06": "最近のこと、\n聞かせて。",
        "general-01": "今日は何を\n話そうか？",
        "general-02": "何でも気軽に\n話してね。",
        "general-03": "今、気になることは\nある？",
        "general-04": "ちょっと\nおしゃべりしよう。",
        "general-05": "一緒に\n考えてみない？",
        "general-06": "最近、何に\n夢中になってる？",
        "general-07": "今日は何か\n聞きたいことある？",
        "general-08": "これから何を\nしてみたい？",
        "general-09": "今、楽しみに\nしていることは？",
        "general-10": "何か相談したい\nことはある？",
        "general-11": "ふと思いついたこと、\n聞かせて。",
        "general-12": "どんな話でも\n聞かせてね。",
        "monthBoundary-01": "新しい月！\n今月のプランは？",
        "monthBoundary-02": "今月は何を\n楽しみたい？",
        "monthBoundary-03": "今月、始めてみたい\nことはある？",
        "monthBoundary-04": "今月はどんな\n一ヶ月だった？",
        "monthBoundary-05": "今月の思い出を\n振り返ってみる？",
        "monthBoundary-06": "来月はどんなことを\nしてみたい？",
    ]

    static func displayText(for greeting: MimoGreeting) -> String {
        lineBreaks[greeting.id] ?? greeting.text
    }

    static func displayText(for text: String) -> String {
        guard let greeting = all.first(where: { $0.text == text }) else { return text }
        return displayText(for: greeting)
    }

}

/// Selects invitations from local data. It never uses the text of a record.
@MainActor
final class MimoGreetingProvider: ObservableObject {
    @Published private(set) var text = "今日は何を話そうか？"
    private var recent: [String] = []
    private var previousContext: Context?
    private var rotateGeneral = false
    private var returnedGreeting: String?
    private var maxLineCharacters = 10

    struct Context: Equatable {
        let period: MimoGreetingPeriod
        let weekday: Int
        let day: Int
        let lastDay: Int
        let hour: Int
        let hasLearning: Bool
        let hasEvidence: Bool

        init(date: Date, world: GrowthWorld, calendar: Calendar = .current) {
            hour = calendar.component(.hour, from: date)
            switch hour {
            case 5..<11: period = .morning
            case 11..<17: period = .daytime
            case 17..<23: period = .evening
            default: period = .lateNight
            }
            weekday = calendar.component(.weekday, from: date)
            day = calendar.component(.day, from: date)
            lastDay = calendar.range(of: .day, in: .month, for: date)?.count ?? 31
            let cutoff = calendar.date(byAdding: .day, value: -7, to: date) ?? date
            let evidence = world.evidence.filter { $0.date >= cutoff && $0.date <= date }
            hasEvidence = !evidence.isEmpty
            hasLearning = evidence.contains { item in
                guard let skill = world.skill(id: item.skillId), let domain = world.domain(id: skill.domainId) else { return false }
                return domain.islandStyle == .learning
            }
        }

        var categories: [MimoGreetingCategory] {
            var result: [MimoGreetingCategory] = []
            if day == 1 || day == lastDay { result.append(.monthBoundary) }
            if weekday == 7 { result.append(.saturday) }
            if weekday == 1 { result.append(.sunday) }
            if weekday == 2 && period == .morning { result.append(.monday) }
            if weekday == 6 && hour >= 12 && hour < 23 { result.append(.friday) }
            if hasLearning { result.append(.learning) }
            if hasEvidence { result.append(.reflection) }
            switch period {
            case .morning: result.append(.morning)
            case .daytime: result.append(.daytime)
            case .evening: result.append(.evening)
            case .lateNight: break
            }
            result.append(.general)
            return result
        }
    }

    static func eligible(_ category: MimoGreetingCategory, context: Context) -> [MimoGreeting] {
        MimoGreetingData.all.filter { greeting in
            guard greeting.category == category, greeting.periods.contains(context.period) else { return false }
            if let day = greeting.monthDay {
                return day == 1 ? context.day == 1 : context.day == context.lastDay
            }
            return true
        }
    }

    /// Called once per foreground visit. Real and demo visits have separate keys.
    func beginVisit(date: Date = .now, world: GrowthWorld, scenario: DemoScenario?, defaults: UserDefaults = .standard) {
        let key = DemoStorage.key("grow.mimo.lastActive.v1", scenario: scenario)
        let previous = defaults.object(forKey: key) as? Date
        defaults.set(date, forKey: key)
        let context = Context(date: date, world: world)
        previousContext = context
        rotateGeneral = false
        let isReturn = previous.map { date.timeIntervalSince($0) > 7 * 24 * 60 * 60 } ?? false
        returnedGreeting = nil
        show(categories: isReturn ? [.welcomeBack] + context.categories : context.categories, context: context)
        if isReturn { returnedGreeting = text }
    }

    func noteBackground(date: Date = .now, scenario: DemoScenario?, defaults: UserDefaults = .standard) {
        defaults.set(date, forKey: DemoStorage.key("grow.mimo.lastActive.v1", scenario: scenario))
    }

    func setBubbleWidth(_ width: CGFloat, fontSize: CGFloat = 12, world: GrowthWorld) {
        guard width > 0 else { return }
        let limit = max(1, Int(width / max(1, fontSize)))
        guard limit != maxLineCharacters else { return }
        maxLineCharacters = limit
        let lines = MimoGreetingData.displayText(for: text).split(separator: "\n", omittingEmptySubsequences: false)
        guard lines.contains(where: { $0.count > limit }) else { return }
        let context = Context(date: .now, world: world)
        previousContext = context
        show(categories: context.categories, context: context)
    }

    func refreshIfNeeded(date: Date = .now, world: GrowthWorld) {
        let context = Context(date: date, world: world)
        guard context != previousContext else { return }
        previousContext = context
        rotateGeneral = false
        show(categories: context.categories, context: context)
    }

    func rotate(date: Date = .now, world: GrowthWorld) {
        let context = Context(date: date, world: world)
        if context != previousContext {
            previousContext = context
            rotateGeneral = false
            show(categories: context.categories, context: context)
            return
        }
        rotateGeneral.toggle()
        let categories = rotateGeneral ? [.general] + context.categories : context.categories
        show(categories: categories, context: context)
    }

    private func show(categories: [MimoGreetingCategory], context: Context) {
        for category in categories {
            let candidates = Self.eligible(category, context: context).filter {
                let lines = MimoGreetingData.displayText(for: $0).split(separator: "\n", omittingEmptySubsequences: false)
                return lines.count <= 2 && lines.allSatisfy { $0.count <= maxLineCharacters } &&
                    (category == .welcomeBack || $0.text != returnedGreeting)
            }
            guard !candidates.isEmpty else { continue }
            var pool: [MimoGreeting] = []
            for historyCount in stride(from: recent.count, through: 0, by: -1) {
                let history = Set(recent.suffix(historyCount))
                pool = candidates.filter { !history.contains($0.text) && $0.text != text }
                if !pool.isEmpty { break }
            }
            guard let choice = pool.randomElement() ?? (candidates.count == 1 && candidates[0].text == text ? candidates[0] : nil) else { continue }
            text = choice.text
            recent.append(choice.text)
            if recent.count > 5 { recent.removeFirst(recent.count - 5) }
            return
        }
    }
}
