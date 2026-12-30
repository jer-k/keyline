#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
python3 Tests/Fixtures.py
plutil -lint Keyline.xcodeproj/project.pbxproj
nice -n 15 swiftc -j 1 -swift-version 5 Sources/{Lesson,Instrument,Library,Import,Session,Foundations}.swift Tests/PracticeTests.swift -o .build/tests
.build/tests "$@"
