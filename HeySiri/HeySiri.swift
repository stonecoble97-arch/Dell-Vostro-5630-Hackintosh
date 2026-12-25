import Foundation
import CoreGraphics
import ApplicationServices

let home = NSHomeDirectory() + "/heysiri"
let logPath = home + "/app.log"

func logLine(_ s: String) {
    let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd HH:mm:ss"
    let line = f.string(from: Date()) + " " + s + "\n"
    if let h = FileHandle(forWritingAtPath: logPath) {
        h.seekToEndOfFile(); h.write(line.data(using: .utf8)!); h.closeFile()
    } else {
        try? line.write(toFile: logPath, atomically: true, encoding: .utf8)
    }
}

func postSiriShortcut() {
    // virtual key 49 = Space; hold Command + Space to open Siri
    guard let src = CGEventSource(stateID: .hidSystemState) else { logLine("no event source"); return }
    let down = CGEvent(keyboardEventSource: src, virtualKey: 49, keyDown: true)
    down?.flags = .maskCommand
    let up = CGEvent(keyboardEventSource: src, virtualKey: 49, keyDown: false)
    up?.flags = .maskCommand
    down?.post(tap: .cghidEventTap)
    usleep(450_000)
    up?.post(tap: .cghidEventTap)
    logLine("posted Cmd+Space (trusted=\(AXIsProcessTrusted()))")
}

if CommandLine.arguments.contains("--trigger") {
    logLine("manual --trigger")
    postSiriShortcut()
    exit(0)
}

// Ask for Accessibility permission if needed (shows the standard macOS dialog).
let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
let options = [promptKey: true] as CFDictionary
let trusted = AXIsProcessTrustedWithOptions(options)
logLine("app starting, accessibility trusted=\(trusted)")

signal(SIGUSR1, SIG_IGN)
let sigsrc = DispatchSource.makeSignalSource(signal: SIGUSR1, queue: .main)
sigsrc.setEventHandler {
    logLine("SIGUSR1 received")
    postSiriShortcut()
}
sigsrc.resume()

let py = home + "/venv/bin/python"
let script = home + "/hey_siri.py"
guard FileManager.default.isExecutableFile(atPath: py), FileManager.default.fileExists(atPath: script) else {
    logLine("listener not installed: run install.sh (missing \(py) or \(script))")
    exit(1)
}
let task = Process()
task.executableURL = URL(fileURLWithPath: py)
task.arguments = [script, "--parent-pid", String(getpid())]
let errPipe = Pipe()
task.standardOutput = errPipe
task.standardError = errPipe
do {
    try task.run()
    logLine("started listener pid \(task.processIdentifier)")
} catch {
    logLine("failed to start python: \(error)")
    exit(1)
}
signal(SIGTERM, SIG_IGN)
signal(SIGINT, SIG_IGN)
let termsrc = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
termsrc.setEventHandler { task.terminate(); logLine("terminated"); exit(0) }
termsrc.resume()
RunLoop.main.run()
