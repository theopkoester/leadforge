import SwiftUI

struct InboxFilterSheet: View {
    @Bindable var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Business name, phone, or notes", text: $viewModel.filters.searchText)
                }

                Section("Category") {
                    TextField("Category", text: $viewModel.filters.searchKeyword, prompt: Text("e.g. roofing"))
                    if !viewModel.inboxCategories.isEmpty {
                        Picker("Known categories", selection: categorySelection) {
                            Text("Any category").tag("")
                            ForEach(viewModel.inboxCategories, id: \.self) { category in
                                Text(category).tag(category)
                            }
                        }
                    }
                }

                Section("Location") {
                    TextField("City", text: $viewModel.filters.city)
                    TextField("State", text: $viewModel.filters.state)
                }

                Section("Website Quality") {
                    Picker("Website type", selection: websiteTypeSelection) {
                        Text("Any type").tag(Optional<WebsiteType>.none)
                        ForEach(WebsiteType.allCases, id: \.self) { type in
                            Text(type.displayLabel).tag(Optional(type))
                        }
                    }
                    Picker("Quality", selection: $viewModel.filters.websiteQuality) {
                        ForEach(WebsiteQualityBand.allCases) { band in
                            Text(band.label).tag(band)
                        }
                    }
                }

                Section("Priority") {
                    Picker("Priority", selection: prioritySelection) {
                        Text("Any priority").tag(Optional<Priority>.none)
                        ForEach(Priority.allCases) { priority in
                            Text(priority.rawValue).tag(Optional(priority))
                        }
                    }
                }

                Section("Contact Status") {
                    Picker("Contact", selection: contactSelection) {
                        Text("Any").tag(Optional<Bool>.none)
                        Text("Contacted").tag(Optional(true))
                        Text("Not contacted").tag(Optional(false))
                    }
                }

                Section("Pipeline Status") {
                    Picker("Pipeline", selection: pipelineSelection) {
                        Text("Any status").tag(Optional<OutreachStatus>.none)
                        ForEach(OutreachStatus.allCases) { status in
                            Text(status.rawValue).tag(Optional(status))
                        }
                    }
                }

                Section("Saved Views") {
                    Button("New Leads") { viewModel.applyNewLeadsView() }
                    Button("Hot Leads") { viewModel.applyHotLeadsView() }
                    Button("Follow-Up Needed") { viewModel.applyFollowUpView() }
                    Toggle("Recently added", isOn: $viewModel.filters.recentlyAdded)
                }

                Section {
                    Button("Clear All Filters", role: .destructive) {
                        viewModel.clearFilters()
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

    private var categorySelection: Binding<String> {
        Binding(
            get: { viewModel.filters.searchKeyword },
            set: { viewModel.filters.searchKeyword = $0 }
        )
    }

    private var websiteTypeSelection: Binding<WebsiteType?> {
        Binding(
            get: { viewModel.filters.websiteType },
            set: {
                viewModel.filters.websiteType = $0
                viewModel.filters.hasWebsite = nil
            }
        )
    }

    private var prioritySelection: Binding<Priority?> {
        Binding(
            get: { viewModel.filters.priorityScore },
            set: { viewModel.filters.priorityScore = $0 }
        )
    }

    private var contactSelection: Binding<Bool?> {
        Binding(
            get: { viewModel.filters.contacted },
            set: { viewModel.filters.contacted = $0 }
        )
    }

    private var pipelineSelection: Binding<OutreachStatus?> {
        Binding(
            get: { viewModel.filters.outreachStatus },
            set: { viewModel.filters.outreachStatus = $0 }
        )
    }
}
