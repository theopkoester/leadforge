import SwiftUI

struct InboxFilterSheet: View {
    @Bindable var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    filterSection(title: "Find in Inbox", icon: "text.magnifyingglass") {
                        TextField("Names, phones, notes…", text: $viewModel.filters.searchText)
                            .textFieldStyle(LeadForgeTextFieldStyle())
                    }

                    filterSection(title: "Quick Filters", icon: "line.3.horizontal.decrease.circle") {
                        LazyVGrid(
                            columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)],
                            spacing: 8
                        ) {
                            InboxFilterChip(title: "High Priority", isOn: highPriorityBinding)
                            InboxFilterChip(title: "No Website", isOn: noWebsiteBinding)
                            InboxFilterChip(title: "Facebook Only", isOn: facebookOnlyBinding)
                            InboxFilterChip(title: "Broken Site", isOn: brokenWebsiteBinding)
                            InboxFilterChip(title: "Recently Added", isOn: $viewModel.filters.recentlyAdded)
                            InboxFilterChip(title: "Contacted", isOn: contactedBinding)
                            InboxFilterChip(title: "Not Contacted", isOn: notContactedBinding)
                        }

                        Button("Clear All Filters") {
                            viewModel.clearFilters()
                        }
                        .font(.caption.weight(.semibold))
                        .buttonStyle(.plain)
                        .foregroundStyle(LeadForgeTheme.focusBorder)
                        .padding(.top, 4)
                    }

                    filterSection(title: "Saved Views", icon: "bookmark.fill") {
                        VStack(spacing: 8) {
                            savedViewRow("New Leads", subtitle: "Uncontacted leads") {
                                viewModel.applyNewLeadsView()
                            }
                            savedViewRow("Hot Leads", subtitle: "High priority, not contacted") {
                                viewModel.applyHotLeadsView()
                            }
                            savedViewRow("Follow-Up Needed", subtitle: "Already contacted") {
                                viewModel.applyFollowUpView()
                            }
                        }
                    }
                }
                .padding(18)
            }
            .background(LeadForgeTheme.appBackground)
            .navigationTitle("Filters")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 520)
        #endif
    }

    private func filterSection<Content: View>(
        title: String,
        icon: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(LeadForgeTheme.bodyText)

            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LeadForgeTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(LeadForgeTheme.cardBorder, lineWidth: 1)
        )
    }

    private func savedViewRow(_ title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(LeadForgeTheme.bodyText)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(LeadForgeTheme.mutedText)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(LeadForgeTheme.sectionTitle)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .background(LeadForgeTheme.inputBackground)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var highPriorityBinding: Binding<Bool> {
        Binding(
            get: { viewModel.filters.priorityScore == .high },
            set: { viewModel.filters.priorityScore = $0 ? .high : nil }
        )
    }

    private var noWebsiteBinding: Binding<Bool> {
        Binding(
            get: { viewModel.filters.hasWebsite == false },
            set: { viewModel.filters.hasWebsite = $0 ? false : nil }
        )
    }

    private var facebookOnlyBinding: Binding<Bool> {
        Binding(
            get: { viewModel.filters.websiteType == .facebookOnly },
            set: { viewModel.filters.websiteType = $0 ? .facebookOnly : nil }
        )
    }

    private var brokenWebsiteBinding: Binding<Bool> {
        Binding(
            get: { viewModel.filters.websiteType == .broken },
            set: { viewModel.filters.websiteType = $0 ? .broken : nil }
        )
    }

    private var contactedBinding: Binding<Bool> {
        Binding(
            get: { viewModel.filters.contacted == true },
            set: { newValue in
                if newValue {
                    viewModel.filters.contacted = true
                } else if viewModel.filters.contacted == true {
                    viewModel.filters.contacted = nil
                }
            }
        )
    }

    private var notContactedBinding: Binding<Bool> {
        Binding(
            get: { viewModel.filters.contacted == false },
            set: { newValue in
                if newValue {
                    viewModel.filters.contacted = false
                } else if viewModel.filters.contacted == false {
                    viewModel.filters.contacted = nil
                }
            }
        )
    }
}

struct InboxFilterChip: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.caption)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
            .padding(.horizontal, 10)
            .foregroundStyle(isOn ? .white : LeadForgeTheme.bodyText)
            .background(isOn ? LeadForgeTheme.primaryButton : LeadForgeTheme.inputBackground)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isOn ? LeadForgeTheme.focusBorder : LeadForgeTheme.inputBorder, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
