import SwiftUI

struct ContentView: View {
    @Bindable var viewModel: GeneratorViewModel

    var body: some View {
        HSplitView {
            GeneratorPane(viewModel: viewModel)
                .frame(minWidth: 380, idealWidth: 420, maxWidth: 520)

            HistoryPane(viewModel: viewModel)
                .frame(minWidth: 360, idealWidth: 440)
        }
        .frame(minWidth: 780, minHeight: 540)
    }
}
