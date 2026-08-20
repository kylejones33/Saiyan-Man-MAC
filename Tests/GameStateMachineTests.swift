import Foundation

private final class EventRecorder {
    var events = [String]()
}

private class RecordingState: GameState {
    let name: String
    var allowedType: AnyClass?
    let recorder: EventRecorder
    var receivedDeltaTime: TimeInterval?

    init(name: String, recorder: EventRecorder) {
        self.name = name
        self.recorder = recorder
    }

    override func isValidNextState(_ stateClass: AnyClass) -> Bool {
        return allowedType == nil || allowedType === stateClass
    }

    override func didEnter(from previousState: GameState?) {
        let current = stateMachine?.currentState === self ? "current" : "not-current"
        recorder.events.append("enter:\(name):\(previousState == nil ? "nil" : "previous"):\(current)")
    }

    override func willExit(to nextState: GameState) {
        let current = stateMachine?.currentState === self ? "current" : "not-current"
        recorder.events.append("exit:\(name):\(current)")
    }

    override func update(deltaTime seconds: TimeInterval) {
        receivedDeltaTime = seconds
    }
}

private final class FirstState: RecordingState {}
private final class SecondState: RecordingState {}
private final class MissingState: RecordingState {}

@main
private enum GameStateMachineTestRunner {
    static func main() {
        let recorder = EventRecorder()
        let first = FirstState(name: "first", recorder: recorder)
        let second = SecondState(name: "second", recorder: recorder)
        first.allowedType = SecondState.self
        second.allowedType = SecondState.self

        let machine = GameStateMachine(states: [first, second])
        expect(machine.currentState == nil, "machine starts without a current state")
        expect(machine.enter(FirstState.self), "registered initial state can be entered")
        expect(machine.currentState === first, "initial state becomes current")
        expect(recorder.events == ["enter:first:nil:current"],
               "initial entry observes the destination as current")
        expect(!machine.enter(MissingState.self), "unregistered state is rejected")
        expect(machine.currentState === first, "rejected transition preserves current state")

        recorder.events.removeAll()
        expect(machine.enter(SecondState.self), "allowed transition succeeds")
        expect(machine.currentState === second, "destination becomes current")
        expect(recorder.events == ["exit:first:current", "enter:second:previous:current"],
               "exit and entry callbacks run in GameplayKit-compatible order")
        expect(machine.enter(SecondState.self), "allowlisted self-transition succeeds")

        machine.update(deltaTime: 1.0 / 60.0)
        expect(second.receivedDeltaTime == 1.0 / 60.0, "updates are forwarded unchanged")

        print("GameStateMachine tests passed")
    }

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
        if !condition() {
            fatalError("Failed: \(message)")
        }
    }
}
