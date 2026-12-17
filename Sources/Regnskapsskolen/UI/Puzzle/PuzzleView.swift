import RegnskapKit
import SwiftUI

/// Forrige / Neste between the puzzles of the list this one was opened from. A nil action is an end of the list.
struct PuzzleStepper {
    let position: Int?
    let count: Int
    let previous: (() -> Void)?
    let next: (() -> Void)?
}

/// One puzzle: the task, the input for its kind, Sjekk / Vis fasit / Forklar / Spør / Neste, and
/// the explanation with its law references once the puzzle is done.
struct PuzzleView: View {
    @Environment(AppStore.self) private var store
    @State private var session: PuzzleSession
    @State private var explanation: String?
    @State private var showTutor = false
    @State private var reported: Bool
    let onResult: (AttemptResult) -> Void
    let onNext: (() -> Void)?
    let stepper: PuzzleStepper?

    init(puzzle: Puzzle, session: PuzzleSession? = nil, onResult: @escaping (AttemptResult) -> Void, onNext: (() -> Void)? = nil, stepper: PuzzleStepper? = nil) {
        _session = State(initialValue: session ?? PuzzleSession(puzzle: puzzle))
        // A finished session that comes back has already been reported: it must not count twice.
        _reported = State(initialValue: session?.isFinished ?? false)
        self.onResult = onResult
        self.onNext = onNext
        self.stepper = stepper
    }

    private var puzzle: Puzzle { session.puzzle }
    private var finished: Bool { session.isFinished }
    private var rates: [MVARate] { store.library?.rates.mvaSatser ?? [] }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 6) {
                    Pill(text: puzzle.kind.navn, color: .skole)
                    Pill(text: store.topic(puzzle.tema)?.navn ?? puzzle.tema)
                    Pill(text: "nivå \(puzzle.vanskelighet)")
                    if puzzle.isEdgeCase { Pill(text: "edge case", color: .warn) }
                    if puzzle.status == .utkast || puzzle.generert { Pill(text: "utkast", color: .warn) }
                    Spacer()
                    if let stepper { steps(stepper) }
                }
                Text(puzzle.tittel).font(.title2.weight(.semibold))
                MarkdownText(puzzle.oppgave).textSelection(.enabled)
                input
                buttons
                if let verdict = session.verdict { VerdictView(verdict: verdict) }
                if session.revealed { AnswerView(puzzle: puzzle, rates: rates) }
                if finished {
                    Divider()
                    Text("Forklaring").font(.headline)
                    MarkdownText(puzzle.forklaring).textSelection(.enabled)
                    ForEach(puzzle.lov, id: \.self) { LawBadge(law: $0) }
                }
                if showTutor { TutorPane(puzzle: puzzle, explanation: explanation) }
            }
            .padding(20)
            .frame(maxWidth: 820, alignment: .leading)
        }
        .themedScreenBackground()
        // Stepping to a neighbour and back shows what was entered, not a blank puzzle.
        .onChange(of: session) { if stepper != nil { store.puzzleRun.keep(session) } }
    }

    private func steps(_ stepper: PuzzleStepper) -> some View {
        HStack(spacing: 8) {
            Button { stepper.previous?() } label: { Label("Forrige", systemImage: "chevron.left") }
                .disabled(stepper.previous == nil)
                .keyboardShortcut(.leftArrow, modifiers: [.command, .option])
                .help("Forrige oppgave (⌥⌘←)")
            if let position = stepper.position {
                Text("\(position) av \(stepper.count)").font(.caption).foregroundStyle(.secondary).monospacedDigit()
            }
            Button { stepper.next?() } label: { HStack(spacing: 4) { Text("Neste"); Image(systemName: "chevron.right") } }
                .disabled(stepper.next == nil)
                .keyboardShortcut(.rightArrow, modifiers: [.command, .option])
                .help("Neste oppgave (⌥⌘→)")
        }
        .controlSize(.small)
    }

    @ViewBuilder
    private var input: some View {
        switch puzzle.payload {
        case .posting(let p):
            PostingView(posting: p, lines: binding(\.posting), disabled: finished)
        case .classify(let p):
            ClassifyView(classify: p, answers: binding(\.classify), perItem: session.verdict?.perItem, disabled: finished)
        case .spot(let p):
            SpotView(spot: p, marked: binding(\.spot), perItem: session.verdict?.perItem, disabled: finished)
        case .number(let p):
            NumberView(answer: p, text: binding(\.number), disabled: finished)
        case .quiz(let p):
            QuizView(quiz: p, selected: binding(\.quiz), showAnswer: finished, disabled: finished)
        case .case(let p):
            CaseView(sak: p, selected: binding(\.case), showAnswer: finished, disabled: finished)
        case .vat(let p):
            VATView(vat: p, rates: rates, behandling: binding(\.vatBehandling), fradrag: binding(\.vatFradrag), disabled: finished)
        case .deadline(let p):
            DeadlineView(deadline: p, day: binding(\.deadline), disabled: finished)
        }
    }

    private var buttons: some View {
        HStack(spacing: 10) {
            Button("Sjekk", action: check).keyboardShortcut(.defaultAction).themedPrimaryButton().disabled(finished)
            Button("Vis fasit", action: reveal).disabled(!session.canReveal || finished)
            if store.claudeStatus.isReady {
                if let verdict = session.verdict, !verdict.correct, !session.revealed {
                    Button("Forklar", action: explain).disabled(store.tutorBusy)
                }
                Button("Spør") { showTutor = true }
            }
            Spacer()
            if let onNext, finished {
                Button("Neste", action: onNext).keyboardShortcut(.return, modifiers: .command).themedPrimaryButton()
            }
        }
    }

    private func check() {
        let verdict = session.check()
        if verdict.correct { report() }
    }

    private func reveal() {
        session.reveal()
        report()
    }

    private func report() {
        guard !reported else { return }
        reported = true
        onResult(session.result)
    }

    private func explain() {
        guard let verdict = session.verdict else { return }
        showTutor = true
        Task { explanation = await store.explain(puzzle: puzzle, attempt: session.attempt.summary(for: puzzle), verdict: verdict) }
    }

    private func binding<T>(_ path: WritableKeyPath<PuzzleAttempt, T>) -> Binding<T> {
        Binding(get: { session.attempt[keyPath: path] }, set: { session.attempt[keyPath: path] = $0 })
    }
}

/// Typed access to each case's payload, so the input views can bind to it.
extension PuzzleAttempt {
    var posting: PostingAttempt {
        get { if case .posting(let v) = self { v } else { [] } }
        set { self = .posting(newValue) }
    }
    var classify: [Int: String] {
        get { if case .classify(let v) = self { v } else { [:] } }
        set { self = .classify(newValue) }
    }
    var spot: Set<Int> {
        get { if case .spot(let v) = self { v } else { [] } }
        set { self = .spot(newValue) }
    }
    var number: String {
        get { if case .number(let v) = self { v } else { "" } }
        set { self = .number(newValue) }
    }
    var quiz: Int? {
        get { if case .quiz(let v) = self { v } else { nil } }
        set { self = .quiz(newValue) }
    }
    var `case`: String? {
        get { if case .case(let v) = self { v } else { nil } }
        set { self = .case(newValue) }
    }
    var vatBehandling: String? {
        get { if case .vat(let b, _) = self { b } else { nil } }
        set { self = .vat(behandling: newValue, fradrag: vatFradrag) }
    }
    var vatFradrag: Bool? {
        get { if case .vat(_, let f) = self { f } else { nil } }
        set { self = .vat(behandling: vatBehandling, fradrag: newValue) }
    }
    var deadline: DayKey? {
        get { if case .deadline(let v) = self { v } else { nil } }
        set { self = .deadline(newValue) }
    }
}
