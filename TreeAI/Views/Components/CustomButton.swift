import SwiftUI

struct CustomButton: View {
    let title: String
    let icon: String?
    let style: ButtonStyle
    let action: (() -> Void)?
    
    enum ButtonStyle {
        case primary
        case secondary
        case tertiary
        case danger
    }
    
    init(
        title: String,
        icon: String? = nil,
        style: ButtonStyle = .primary,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.icon = icon
        self.style = style
        self.action = action
    }
    
    var body: some View {
        if let action = action {
            Button(action: action) {
                buttonContent
            }
            .buttonStyle(PlainButtonStyle())
        } else {
            buttonContent
        }
    }
    
    private var buttonContent: some View {
        HStack(spacing: 8) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .medium))
            }
            
            Text(title)
                .compatibleFontWeight(.semibold)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 44)
        .background(backgroundColor)
        .foregroundColor(textColor)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(borderColor, lineWidth: borderWidth)
        )
    }
    
    private var backgroundColor: Color {
        switch style {
        case .primary:
            return .treeGreenLight
        case .secondary:
            return Color.cardHeaderBackground
        case .tertiary:
            return Color.clear
        case .danger:
            return .statusError
        }
    }
    
    private var textColor: Color {
        switch style {
        case .primary:
            return Color.black
        case .secondary, .tertiary:
            return .textPrimary
        case .danger:
            return .textPrimary
        }
    }
    
    private var borderColor: Color {
        switch style {
        case .primary, .danger:
            return Color.clear
        case .secondary, .tertiary:
            return .borderGray
        }
    }
    
    private var borderWidth: CGFloat {
        switch style {
        case .primary, .danger:
            return 0
        case .secondary, .tertiary:
            return 1
        }
    }
}

// MARK: - Large Button Variant
struct CustomButtonLarge: View {
    let title: String
    let icon: String?
    let style: CustomButton.ButtonStyle
    let action: (() -> Void)?
    
    init(
        title: String,
        icon: String? = nil,
        style: CustomButton.ButtonStyle = .primary,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.icon = icon
        self.style = style
        self.action = action
    }
    
    var body: some View {
        Button(action: action ?? {}) {
            HStack(spacing: 12) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .medium))
                }
                
                Text(title)
                    .font(.system(size: 16, weight: .medium))
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(backgroundColor)
            .foregroundColor(textColor)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor, lineWidth: borderWidth)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var backgroundColor: Color {
        switch style {
        case .primary:
            return .treeGreenLight
        case .secondary:
            return Color.cardHeaderBackground
        case .tertiary:
            return Color.clear
        case .danger:
            return .statusError
        }
    }
    
    private var textColor: Color {
        switch style {
        case .primary:
            return Color.black
        case .secondary, .tertiary:
            return .textPrimary
        case .danger:
            return .textPrimary
        }
    }
    
    private var borderColor: Color {
        switch style {
        case .primary, .danger:
            return Color.clear
        case .secondary, .tertiary:
            return .borderGray
        }
    }
    
    private var borderWidth: CGFloat {
        switch style {
        case .primary, .danger:
            return 0
        case .secondary, .tertiary:
            return 1
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        CustomButton(title: "Primary Button", icon: "plus.circle.fill", style: .primary)
        CustomButton(title: "Secondary Button", icon: "arrow.right", style: .secondary)
        CustomButton(title: "Tertiary Button", style: .tertiary)
        CustomButton(title: "Danger Button", icon: "trash.fill", style: .danger)
        
        CustomButtonLarge(title: "Large Primary", icon: "checkmark.circle.fill", style: .primary)
    }
    .padding()
    .background(Color.appBackground)
    .preferredColorScheme(.dark)
} 