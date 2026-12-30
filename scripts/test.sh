#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
python3 Tests/Fixtures.py
plutil -lint Keyline.xcodeproj/project.pbxproj
swiftc -swift-version 5 Sources/{Lesson,Instrument,Library,Import,Session}.swift Tests/PracticeTests.swift -o .build/tests
.build/tests "$@"
