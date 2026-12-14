import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

@main
struct PasswordGeneratorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var viewModel = GeneratorViewModel()

    var body: some Scene {
        WindowGroup("Password Generator") {
            ContentView(viewModel: viewModel)
        }
        .defaultSize(width: 880, height: 620)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("Password") {
                Button("Generate New Password") {
                    viewModel.generate(recordInHistory: true)
                }
                .keyboardShortcut("g", modifiers: .command)

                Button("Copy Current Password") {
                    viewModel.copyCurrentPassword()
                }
                .keyboardShortcut("c", modifiers: [.command, .shift])

                Button(viewModel.isCurrentRevealed ? "Hide Current Password" : "Reveal Current Password") {
                    viewModel.isCurrentRevealed.toggle()
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])
            }
        }
    }
}
