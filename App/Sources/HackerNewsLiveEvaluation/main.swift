import Darwin
import EventIntelligenceNetwork
import Foundation

@main
enum HackerNewsLiveEvaluationCommand {
    static func main() async {
        do {
            let summary = try await HackerNewsLiveEvaluationRunner().readableSummary(maxStories: 5)
            print(summary)
        } catch {
            let message = "Hacker News live evaluation failed: \(error)\n"
            FileHandle.standardError.write(Data(message.utf8))
            exit(1)
        }
    }
}
