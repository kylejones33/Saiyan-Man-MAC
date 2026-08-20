//
//  GameStateMachine.swift
//  MegaManMAC
//

import Foundation

/// A lightweight state base class used by the game's player state machines.
///
/// This provides the state lifecycle API that the game relies on while keeping
/// transition behavior owned by the project.
class GameState: NSObject {
    private(set) weak var stateMachine: GameStateMachine?

    func isValidNextState(_ stateClass: AnyClass) -> Bool {
        return true
    }

    func didEnter(from previousState: GameState?) {}

    func willExit(to nextState: GameState) {}

    func update(deltaTime seconds: TimeInterval) {}

    fileprivate func attach(to stateMachine: GameStateMachine) {
        self.stateMachine = stateMachine
    }
}

/// An exact-type state registry with explicit, synchronous transitions.
class GameStateMachine: NSObject {
    private var statesByType = [ObjectIdentifier: GameState]()
    private(set) var currentState: GameState?

    init(states: [GameState]) {
        super.init()

        for state in states {
            let identifier = ObjectIdentifier(type(of: state))
            precondition(statesByType[identifier] == nil,
                         "Only one instance of each state type can be registered")
            statesByType[identifier] = state
            state.attach(to: self)
        }
    }

    func state<T: GameState>(forClass stateClass: T.Type) -> T? {
        let identifier = ObjectIdentifier(stateClass)
        return statesByType[identifier] as? T
    }

    func canEnterState(_ stateClass: AnyClass) -> Bool {
        guard statesByType[ObjectIdentifier(stateClass)] != nil else {
            return false
        }

        guard let currentState = currentState else {
            return true
        }

        return currentState.isValidNextState(stateClass)
    }

    @discardableResult
    func enter(_ stateClass: AnyClass) -> Bool {
        guard canEnterState(stateClass),
              let nextState = statesByType[ObjectIdentifier(stateClass)] else {
            return false
        }

        let previousState = currentState
        previousState?.willExit(to: nextState)
        currentState = nextState
        nextState.didEnter(from: previousState)
        return true
    }

    func update(deltaTime seconds: TimeInterval) {
        currentState?.update(deltaTime: seconds)
    }
}
