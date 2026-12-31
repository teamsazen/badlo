import SwiftUI

/// Choose a company, add its key, then choose a model.
struct ModelCard: View {
    @Binding var chosen: AIModel
    @Binding var keys: Set<Provider>
    @State private var provider: Provider
    @State private var isAsking = false

    init(chosen: Binding<AIModel>, keys: Binding<Set<Provider>>) {
        _chosen = chosen
        _keys = keys
        _provider = State(initialValue: chosen.wrappedValue.provider)
    }

    var body: some View {
        Card(title: keys.isEmpty ? "Choose your AI" : "Model") {
            Picker("Company", selection: $provider) {
                ForEach(Provider.allCases) { Text($0.name).tag($0) }
            }
            .pickerStyle(.segmented)
            Group {
                if keys.contains(provider) {
                    models
                } else {
                    KeyField(provider: provider) {
                        keys.insert(provider)
                        chosen = provider.usualModel
                    }
                }
            }
            .id(provider)
        }
        .sensoryFeedback(.selection, trigger: chosen)
    }

    @ViewBuilder private var models: some View {
        VStack(spacing: 0) {
            ForEach(provider.models) { model in
                Button { chosen = model } label: { row(model) }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(model == chosen ? .isSelected : [])
            }
        }
        Button("Remove \(provider.name) Key", role: .destructive) { isAsking = true }
            .frame(minHeight: 44)
            .confirmationDialog("Remove the key from this iPhone?", isPresented: $isAsking, titleVisibility: .visible) {
                Button("Remove Key", role: .destructive, action: removeKey)
            }
    }

    private func row(_ model: AIModel) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.name).fontWeight(model == chosen ? .semibold : .regular)
                Text(model.note).font(.footnote).foregroundStyle(Tone.muted)
            }
            Spacer()
            Image(systemName: "checkmark")
                .fontWeight(.semibold)
                .foregroundStyle(Tone.sky)
                .opacity(model == chosen ? 1 : 0)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 56)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func removeKey() {
        APIKey.delete(provider)
        keys.remove(provider)
        if chosen.provider == provider, let other = keys.first { chosen = other.usualModel }
    }
}
