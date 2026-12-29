import AppKit

enum SystemSound: String {
    case success = "payment_success.aif"
    case failure = "payment_failure.aif"

    static let folder = "/System/Library/Components/CoreAudio.component/Contents/SharedSupport/SystemSounds/system/"

    func play() {
        NSSound(contentsOfFile: SystemSound.folder + rawValue, byReference: true)?.play()
    }
}
