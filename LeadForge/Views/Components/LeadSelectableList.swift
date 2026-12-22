import SwiftUI

private struct LeadRowSelectedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var leadRowSelected: Bool {
        get { self[LeadRowSelectedKey.self] }
        set { self[LeadRowSelectedKey.self] = newValue }
    }
}

struct LeadSelectableList<Row: View>: View {
    let leads: [Business]
    @Binding var selectedLeadID: String?
    @ViewBuilder var row: (Business) -> Row

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 4) {
                ForEach(leads) { lead in
                    let isSelected = selectedLeadID == lead.id
                    Button {
                        selectedLeadID = lead.id
                    } label: {
                        row(lead)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(isSelected ? LeadForgeTheme.selectedRowFill : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall))
                            .environment(\.leadRowSelected, isSelected)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
        }
        .background(LeadForgeTheme.listBackground)
    }
}
