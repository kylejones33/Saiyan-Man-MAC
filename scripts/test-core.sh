#!/bin/sh

set -eu

project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
build_directory=$(mktemp -d "${TMPDIR:-/tmp}/megaman-core-tests.XXXXXX")
trap 'rm -rf "$build_directory"' EXIT

xcrun swiftc \
    -swift-version 4 \
    "$project_root/MegaManMAC/GameStateMachine.swift" \
    "$project_root/Tests/GameStateMachineTests.swift" \
    -o "$build_directory/GameStateMachineTests"
"$build_directory/GameStateMachineTests"

xcrun swiftc \
    -swift-version 4 \
    "$project_root/MegaManMAC/NESPlayerPhysics.swift" \
    "$project_root/Tests/NESPlayerPhysicsTests.swift" \
    -o "$build_directory/NESPlayerPhysicsTests"
"$build_directory/NESPlayerPhysicsTests"
