import SwiftUI

enum LeadFinderPresentation {
    case sidebar
    case overlay
}

struct LeadFinderView: View {
    @Bindable var viewModel: AppViewModel
    var presentation: LeadFinderPresentation = .sidebar
    var onDismiss: (() -> Void)?

    private var horizontalPadding: CGFloat {
        presentation == .overlay ? 22 : 18
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            usageCounter
            ScrollView {
                searchContent
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, presentation == .overlay ? 8 : 4)
                    .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
            searchFooter
        }
        .background(LeadForgeTheme.sidebarBackground)
    }

    // MARK: - Chrome

    private var header: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("LeadFinder")
                        .font(.system(size: presentation == .overlay ? 22 : 24, weight: .bold))
                        .foregroundStyle(LeadForgeTheme.primaryText)
                    Text(statusSubtitle)
                        .font(.subheadline)
                        .foregroundStyle(LeadForgeTheme.mutedText)
                        .lineLimit(1)
                }
                Spacer()
                if presentation == .overlay {
                    Button {
                        onDismiss?()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(LeadForgeTheme.bodyText)
                            .frame(width: 34, height: 34)
                            .background(LeadForgeTheme.cardBackground)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(LeadForgeTheme.cardBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close LeadFinder")
                }
            }
            .padding(.horizontal, horizontalPadding)
            .padding(.top, presentation == .overlay ? 22 : 20)
            .padding(.bottom, 16)

            Divider().overlay(LeadForgeTheme.cardBorder)
        }
    }

    @ViewBuilder
    private var usageCounter: some View {
        if viewModel.usesAPI, let usage = viewModel.placesUsage {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text("API requests")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(LeadForgeTheme.fieldLabel)
                        .textCase(.uppercase)
                    Spacer(minLength: 8)
                    Text("\(usage.requestCount) / \(usage.limit)")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(usageTint(usage))
                }

                ProgressView(
                    value: Double(min(usage.requestCount, usage.limit)),
                    total: Double(max(usage.limit, 1))
                )
                .progressViewStyle(.linear)
                .tint(usageTint(usage))

                Text(usageCaption(usage))
                    .font(.caption)
                    .foregroundStyle(LeadForgeTheme.mutedText)
            }
            .padding(.horizontal, horizontalPadding)
            .padding(.top, 14)
            .padding(.bottom, 4)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(usage.requestCount) of \(usage.limit) API requests used this month")
        }
    }

    private func usageTint(_ usage: PlacesUsage) -> Color {
        usage.remaining == 0
            ? LeadForgeTheme.badgeForeground(.warning)
            : LeadForgeTheme.focusBorder
    }

    private func usageCaption(_ usage: PlacesUsage) -> String {
        if usage.remaining == 0 {
            return "Monthly limit reached"
        }
        return "Used in \(monthName(usage.month))"
    }

    private func monthName(_ month: String) -> String {
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.timeZone = TimeZone(secondsFromGMT: 0)
        parser.dateFormat = "yyyy-MM"
        guard let date = parser.date(from: month) else { return "this month" }
        let display = DateFormatter()
        display.locale = Locale.current
        display.timeZone = TimeZone(secondsFromGMT: 0)
        display.dateFormat = "MMMM"
        return display.string(from: date)
    }

    private var statusSubtitle: String {
        let count = viewModel.filteredLeads.count
        return "\(count) lead\(count == 1 ? "" : "s") in inbox"
    }

    private var searchFooter: some View {
        VStack(spacing: 10) {
            Divider().overlay(LeadForgeTheme.cardBorder)

            Button(viewModel.isSearching ? "Searching…" : "Run Search") {
                Task { await viewModel.runSearch() }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(viewModel.isSearching)
            .padding(.horizontal, horizontalPadding)
            .padding(.top, 4)

            Button("Refresh Leads") {
                Task { await viewModel.refreshLeads() }
            }
            .font(.subheadline.weight(.semibold))
            .buttonStyle(.plain)
            .foregroundStyle(LeadForgeTheme.mutedText)
            .disabled(viewModel.isSearching || viewModel.isLoading)
            .padding(.bottom, presentation == .overlay ? 22 : 14)
        }
        .background(LeadForgeTheme.sidebarBackground)
    }

    // MARK: - Search

    private var searchContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            finderCard(title: "New Search", icon: "magnifyingglass") {
                VStack(alignment: .leading, spacing: 20) {
                    finderField(
                        "Business Type",
                        prompt: "e.g. roofing, plumbing",
                        text: $viewModel.searchForm.keyword,
                        icon: "building.2"
                    )

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Location")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(LeadForgeTheme.fieldLabel)
                            .textCase(.uppercase)

                        HStack(alignment: .top, spacing: 12) {
                            finderField(
                                "City",
                                prompt: "Lakeland",
                                text: $viewModel.searchForm.city,
                                icon: "mappin.and.ellipse"
                            )
                            finderField(
                                "State",
                                prompt: "FL",
                                text: $viewModel.searchForm.state,
                                icon: "map"
                            )
                            .frame(width: presentation == .overlay ? 96 : 80)
                        }
                    }

                    Divider().overlay(LeadForgeTheme.cardBorder)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Options")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(LeadForgeTheme.fieldLabel)
                            .textCase(.uppercase)

                        optionRow(
                            title: "Result limit",
                            subtitle: "Max leads to fetch"
                        ) {
                            Stepper(value: $viewModel.searchForm.limit, in: 1...(viewModel.usesAPI ? 100 : 999)) {
                                Text("\(viewModel.searchForm.limit)")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(LeadForgeTheme.bodyText)
                                    .monospacedDigit()
                                    .frame(minWidth: 28)
                            }
                        }

                        optionRow(
                            title: "Use sample data",
                            subtitle: "No Google API key required"
                        ) {
                            Toggle("", isOn: $viewModel.searchForm.useSampleData)
                                .labelsHidden()
                                .tint(LeadForgeTheme.primaryButton)
                        }
                        .platformHelp("Run the full GUI flow without a Google API key.")
                    }
                }
            }
        }
    }

    // MARK: - Components

    private func finderCard<Content: View>(
        title: String,
        icon: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(title, systemImage: icon)
                .font(.headline.weight(.semibold))
                .foregroundStyle(LeadForgeTheme.bodyText)

            content()
        }
        .padding(presentation == .overlay ? 20 : 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LeadForgeTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(LeadForgeTheme.cardBorder, lineWidth: 1)
        )
    }

    private func finderField(
        _ label: String,
        prompt: String,
        text: Binding<String>,
        icon: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(LeadForgeTheme.fieldLabel)

            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(LeadForgeTheme.sectionTitle)
                    .frame(width: 18)

                TextField(prompt, text: text)
                    .textFieldStyle(.plain)
                    .font(.body)
                    .foregroundStyle(LeadForgeTheme.bodyText)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(LeadForgeTheme.inputBackground)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
            )
        }
    }

    private func optionRow<Control: View>(
        title: String,
        subtitle: String,
        @ViewBuilder control: () -> Control
    ) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(LeadForgeTheme.bodyText)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(LeadForgeTheme.mutedText)
            }
            Spacer(minLength: 8)
            control()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(LeadForgeTheme.inputBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
        )
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(LeadForgeTheme.primaryButton.opacity(configuration.isPressed ? 0.85 : 1))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(LeadForgeTheme.cardBackground.opacity(configuration.isPressed ? 0.85 : 1))
            .foregroundStyle(LeadForgeTheme.bodyText)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
            )
    }
}

struct FilterButtonStyle: ButtonStyle {
    let isOn: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(isOn ? LeadForgeTheme.primaryButton : LeadForgeTheme.inputBackground)
            .foregroundStyle(isOn ? .white : LeadForgeTheme.bodyText)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isOn ? LeadForgeTheme.focusBorder : LeadForgeTheme.inputBorder, lineWidth: 1)
            )
    }
}

struct SavedViewButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(LeadForgeTheme.inputBackground.opacity(configuration.isPressed ? 0.85 : 1))
            .foregroundStyle(LeadForgeTheme.bodyText)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
            )
    }
}
