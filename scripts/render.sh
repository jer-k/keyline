#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
swiftc -swift-version 5 Sources/{Lesson,ScoreView,PracticeView,Instrument,Session,Library,Import}.swift Tests/Render.swift -o .build/render
.build/render
