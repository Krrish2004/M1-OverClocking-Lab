#!/bin/bash
set -eu
cd "$(dirname "$0")"
bash check-optimize.sh
swiftc -parse-as-library ../Sources/App/Optimizer.swift CheckOptimizer.swift -o ../.build.noindex/CheckOptimizer
../.build.noindex/CheckOptimizer
swiftc -parse-as-library -import-objc-header ../Sources/Hardware/Sensors.h \
    ../Sources/App/Tuning.swift Profiles.swift ../.build.noindex/Objects/Power.o \
    -framework IOKit -o ../.build.noindex/ProfileChecks
../.build.noindex/ProfileChecks
