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
                        ForEach(viewModel.inboxCategories, id: \.self) { category in
                            multiSelectRow(
                                title: category,
                                isSelected: viewModel.filters(for: scope).selectedCategories.contains(category)
                            ) {
                                toggleCategory(category)
                            }
                        }
                    }
                }

                Section("Location") {
                    TextField("City", text: filterBinding(\.city))
                    TextField("State", text: filterBinding(\.state))
                }

                Section("Website") {
                    ForEach(WebsiteType.allCases, id: \.self) { type in
                        multiSelectRow(
                            title: type.displayLabel,
                            isSelected: viewModel.filters(for: scope).websiteTypes.contains(type)
                        ) {
                            toggleWebsiteType(type)
                        }
                    }
                }

                Section("Website Quality") {
                    ForEach(WebsiteQualityBand.allCases.filter { $0 != .any }) { band in
                        multiSelectRow(
                            title: band.label,
                            isSelected: viewModel.filters(for: scope).websiteQualities.contains(band)
                        ) {
                            toggleWebsiteQuality(band)
                        }
                    }
                }

                Section("Priority") {
                    ForEach(Priority.allCases) { priority in
                        multiSelectRow(
                            title: priority.rawValue,
                            isSelected: viewModel.filters(for: scope).priorityScores.contains(priority)
                        ) {
                            togglePriority(priority)
                        }
                    }
                }

                Section("Contact Status") {
                    multiSelectRow(
                        title: "Contacted",
                        isSelected: viewModel.filters(for: scope).contactedValues.contains(true)
                    ) {
                        toggleContacted(true)
                    }
                    multiSelectRow(
                        title: "Not contacted",
                        isSelected: viewModel.filters(for: scope).contactedValues.contains(false)
                    ) {
                        toggleContacted(false)
                    }
                }

                Section("Pipeline Status") {
                    ForEach(OutreachStatus.allCases) { status in
                        multiSelectRow(
                            title: status.rawValue,
                            isSelected: viewModel.filters(for: scope).outreachStatuses.contains(status)
                        ) {
                            togglePipeline(status)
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

    private func multiSelectRow(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .foregroundStyle(LeadForgeTheme.primaryText)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(LeadForgeTheme.selectedAccent)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func toggleCategory(_ category: String) {
        var updated = viewModel.filters(for: scope)
        if updated.selectedCategories.contains(category) {
            updated.selectedCategories.remove(category)
        } else {
            updated.selectedCategories.insert(category)
        }
        viewModel.setFilters(updated, for: scope)
    }

    private func toggleWebsiteType(_ type: WebsiteType) {
        var updated = viewModel.filters(for: scope)
        if updated.websiteTypes.contains(type) {
            updated.websiteTypes.remove(type)
        } else {
            updated.websiteTypes.insert(type)
        }
        updated.hasWebsite = nil
        viewModel.setFilters(updated, for: scope)
    }

    private func toggleWebsiteQuality(_ band: WebsiteQualityBand) {
        var updated = viewModel.filters(for: scope)
        if updated.websiteQualities.contains(band) {
            updated.websiteQualities.remove(band)
        } else {
            updated.websiteQualities.insert(band)
        }
        viewModel.setFilters(updated, for: scope)
    }

    private func togglePriority(_ priority: Priority) {
        var updated = viewModel.filters(for: scope)
        if updated.priorityScores.contains(priority) {
            updated.priorityScores.remove(priority)
        } else {
            updated.priorityScores.insert(priority)
        }
        viewModel.setFilters(updated, for: scope)
    }

    private func toggleContacted(_ value: Bool) {
        var updated = viewModel.filters(for: scope)
        if updated.contactedValues.contains(value) {
            updated.contactedValues.remove(value)
        } else {
            updated.contactedValues.insert(value)
        }
        viewModel.setFilters(updated, for: scope)
    }

    private func togglePipeline(_ status: OutreachStatus) {
        var updated = viewModel.filters(for: scope)
        if updated.outreachStatuses.contains(status) {
            updated.outreachStatuses.remove(status)
        } else {
            updated.outreachStatuses.insert(status)
        }
        viewModel.setFilters(updated, for: scope)
    }
}
