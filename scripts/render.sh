#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
nice -n 15 swiftc -j 1 -swift-version 5 Sources/{Lesson,ScoreView,PracticeView,Instrument,Session,Library,Import,Foundations,FoundationView}.swift Tests/Render.swift -o .build/render
.build/render
