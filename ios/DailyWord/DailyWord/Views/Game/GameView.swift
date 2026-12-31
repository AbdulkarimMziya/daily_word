import SwiftUI

/// The game screen's wrapper: owns the view models, loads the puzzle, and turns
/// their state into a GameScreen for GameViewContent to draw.
struct GameView: View {
    /// A past day from the archive, or nil for today.
    let date: Date?
    /// A random practice word instead of a day's puzzle. `date` is ignored.
    let isPractice: Bool
    let onShowStats: () -> Void
    /// Leaves the game: back to Home for today, back to the list for an archive day.
    let onDone: () -> Void

    @State private var model: GameViewModel
    @State private var stats: StatsViewModel
    @State private var isResultShown = false
    @State private var isRulesShown = false

    init(repository: PuzzleRepository, store: LocalStore, date: Date? = nil, isPractice: Bool = false,
         onShowStats: @escaping () -> Void = {}, onDone: @escaping () -> Void = {}) {
        self.date = date
        self.isPractice = isPractice
        self.onShowStats = onShowStats
        self.onDone = onDone
        _model = State(initialValue: GameViewModel(repository: repository, store: store))
        _stats = State(initialValue: StatsViewModel(store: store))
    }

    var body: some View {
        GameViewContent(
            screen: screen,
            isResultShown: isResultShown,
            actions: .init(
                onType: { model.type($0) },
                onDelete: { model.delete() },
                onSubmit: { model.submit() },
                onRetry: { Task { await load() } },
                onShowStats: onShowStats,
                onDone: onDone,
                onShowRules: { isRulesShown = true },
                onDismissResult: { isResultShown = false },
                onPlayAgain: playAgain
            )
        )
        .task { await load() }
        .sheet(isPresented: $isRulesShown) {
            HowToPlayView(onClose: { isRulesShown = false })
                .presentationBackground(Color.background)
                .presentationDragIndicator(.visible)
        }
        .onChange(of: model.isFinished) { _, finished in
            guard finished else { return }
            stats.refresh()
            isResultShown = true
        }
        .sensoryFeedback(.error, trigger: model.message) { _, new in new != nil && !model.isFinished }
        .sensoryFeedback(.success, trigger: model.status) { _, new in new == .won }
    }

    private func load() async {
        if isPractice {
            await model.loadPractice()
        } else {
            await model.load(for: date ?? .now)
        }
    }

    private func playAgain() {
        isResultShown = false
        Task { await model.loadPractice() }
    }

    // MARK: View model → plain values

    private var screen: GameScreen {
        GameScreen(
            phase: phase,
            subtitle: subtitle,
            isArchiveDay: date != nil && !isPractice,
            isPractice: isPractice,
            board: board,
            keys: model.keyColours,
            message: model.message,
            result: result
        )
    }

    private var phase: GameScreen.Phase {
        switch model.status {
        case .loading: .loading
        case .playing: .playing
        case .won, .lost: .finished
        case .failed(let error): .failed(error.userMessage)
        }
    }

    private var subtitle: String {
        if isPractice { return "Practice · doesn't count toward stats" }
        guard let puzzle = model.puzzle else { return " " }
        let day = DayKey.date(for: puzzle.date, in: .current)?
            .formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()) ?? puzzle.date
        return date == nil ? "#\(puzzle.puzzleNumber) · \(day)" : "Archive · #\(puzzle.puzzleNumber) · \(day)"
    }

    /// Scored rows, then the row being typed (with the active square), then empty rows.
    private var board: [[BoardCell]] {
        var rows = model.rows.map { row in
            zip(row.word, row.tiles).map { BoardCell(letter: $0, state: .scored($1)) }
        }
        if rows.count < GameViewModel.maxGuesses {
            let typed = Array(model.currentGuess)
            rows.append((0..<5).map { i in
                if i < typed.count { return BoardCell(letter: typed[i], state: .typed) }
                if i == typed.count && model.status == .playing { return BoardCell(letter: nil, state: .active) }
                return .empty
            })
        }
        while rows.count < GameViewModel.maxGuesses {
            rows.append(Array(repeating: .empty, count: 5))
        }
        return rows
    }

    private var result: ResultSummary? {
        guard model.isFinished else { return nil }
        let won = model.status == .won
        return ResultSummary(
            won: won,
            guessCount: model.rows.count,
            answer: model.answer.uppercased(),
            streak: stats.stats.currentStreak,
            winPercent: stats.stats.winPercent,
            distribution: stats.stats.distribution,
            highlightRow: won ? model.rows.count - 1 : nil,
            nextPuzzle: date == nil && !isPractice ? Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: .now)) : nil,
            isPractice: isPractice
        )
    }
}
