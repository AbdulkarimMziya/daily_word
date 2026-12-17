import SwiftUI

/// The archive's wrapper: owns ArchiveViewModel and the filter, rebuilds the list
/// each time it appears (so a game just played shows up), and handles opening a day.
struct ArchiveView: View {
    let onOpen: (Date) -> Void

    @State private var model: ArchiveViewModel
    @State private var filter = ArchiveFilter.all

    init(store: LocalStore, onOpen: @escaping (Date) -> Void) {
        self.onOpen = onOpen
        _model = State(initialValue: ArchiveViewModel(store: store))
    }

    var body: some View {
        ArchiveViewContent(
            sections: model.sections(filter),
            filter: filter,
            onSelectFilter: { filter = $0 },
            onOpen: { day in
                if let date = model.date(for: day) { onOpen(date) }
            }
        )
        .navigationTitle("Archive")
        .toolbarBackground(Color.background, for: .navigationBar)
        .onAppear { model.refresh() }
    }
}
