import SwiftUI

struct GameSetupView: View {
    @State private var playerName: String = ""
    @State private var selectedGender: PlayerGender = .unspecified
    var onContinue: ((String, PlayerGender) -> Void)?
    
    var body: some View {
        VStack(spacing: 24) {
            Text("Get Ready")
                .font(.largeTitle.bold())
                .padding(.top, 40)

            VStack(alignment: .leading, spacing: 16) {
                Text("Your Name")
                    .font(.headline)
                TextField("Enter your name", text: $playerName)
                    .textFieldStyle(.roundedBorder)
                    .padding(.bottom, 10)
                
                Text("Your Gender")
                    .font(.headline)
                Picker("Gender", selection: $selectedGender) {
                    ForEach(PlayerGender.allCases, id: \.self) { gender in
                        Text(gender.displayName).tag(gender)
                    }
                }
                .pickerStyle(.segmented)
            }
            .padding(.horizontal)

            Button(action: {
                onContinue?(playerName, selectedGender)
            }) {
                Text("Continue")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
            }
            .padding(.horizontal)
            .disabled(playerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            Spacer()
        }
    }
}

enum PlayerGender: String, CaseIterable {
    case male = "Male"
    case female = "Female"
    case nonbinary = "Non-binary"
    case unspecified = "Unspecified"
    
    var displayName: String {
        switch self {
        case .male: return "Male"
        case .female: return "Female"
        case .nonbinary: return "Non-binary"
        case .unspecified: return "Prefer not to say"
        }
    }
}

#Preview {
    GameSetupView { name, gender in
        print("Name: \(name), Gender: \(gender)")
    }
}
