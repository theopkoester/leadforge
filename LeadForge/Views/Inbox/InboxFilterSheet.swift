import SwiftUI

struct InboxFilterSheet: View {
    @Bindable var viewModel: AppViewModel
    var scope: LeadFilterScope = .inbox
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Business name, phone, or notes", text: filterBinding(\.searchText))
                }

                Section("Category") {
                    TextField("Category", text: filterBinding(\.searchKeyword), prompt: Text("e.g. roofing"))
                    if !viewModel.inboxCategories.isEmpty {
                        Picker("Known categories", selection: filterBinding(\.searchKeyword)) {
                            Text("Any category").tag("")
                            ForEach(viewModel.inboxCategories, id: \.self) { category in
                                Text(category).tag(category)
                            }
                        }
                    }
                }

                Section("Location") {
                    TextField("City", text: filterBinding(\.city))
                    TextField("State", text: filterBinding(\.state))
                }

                Section("Website Quality") {
                    Picker("Website type", selection: websiteTypeSelection) {
                        Text("Any type").tag(Optional<WebsiteType>.none)
                        ForEach(WebsiteType.allCases, id: \.self) { type in
                            Text(type.displayLabel).tag(Optional(type))
                        }
                    }
                    Picker("Quality", selection: filterBinding(\.websiteQuality)) {
                        ForEach(WebsiteQualityBand.allCases) { band in
                            Text(band.label).tag(band)
                        }
                    }
                }

                Section("Priority") {
                    Picker("Priority", selection: optionalBinding(\.priorityScore)) {
                        Text("Any priority").tag(Optional<Priority>.none)
                        ForEach(Priority.allCases) { priority in
                            Text(priority.rawValue).tag(Optional(priority))
                        }
                    }
                }

                Section("Contact Status") {
                    Picker("Contact", selection: optionalBinding(\.contacted)) {
                        Text("Any").tag(Optional<Bool>.none)
                        Text("Contacted").tag(Optional(true))
                        Text("Not contacted").tag(Optional(false))
                    }
                }

                Section("Pipeline Status") {
                    Picker("Pipeline", selection: optionalBinding(\.outreachStatus)) {
                        Text("Any status").tag(Optional<OutreachStatus>.none)
                        ForEach(OutreachStatus.allCases) { status in
                            Text(status.rawValue).tag(Optional(status))
                        }
                    }
                }

                Section("Saved Views") {
                    Button("New Leads") { viewModel.applyNewLeadsView(for: scope) }
                    Button("Hot Leads") { viewModel.applyHotLeadsView(for: scope) }
                    Button("Follow-Up Needed") { viewModel.applyFollowUpView(for: scope) }
                    Toggle("Recently added", isOn: filterBinding(\.recentlyAdded))
                }

                Section {
                    Button("Clear All Filters", role: .destructive) {
                        viewModel.clearFilters(for: scope)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Filters")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 560)
        #endif
    }

    private func filterBinding<Value>(_ keyPath: WritableKeyPath<LeadFilters, Value>) -> Binding<Value> {
        Binding(
            get: { viewModel.filters(for: scope)[keyPath: keyPath] },
            set: { newValue in
                var updated = viewModel.filters(for: scope)
                updated[keyPath: keyPath] = newValue
                viewModel.setFilters(updated, for: scope)
            }
        )
    }

    private func optionalBinding<Value>(_ keyPath: WritableKeyPath<LeadFilters, Value?>) -> Binding<Value?> {
        filterBinding(keyPath)
    }

    private var websiteTypeSelection: Binding<WebsiteType?> {
        Binding(
            get: { viewModel.filters(for: scope).websiteType },
            set: {
                var updated = viewModel.filters(for: scope)
                updated.websiteType = $0
                updated.hasWebsite = nil
                viewModel.setFilters(updated, for: scope)
            }
        )
    }
}
