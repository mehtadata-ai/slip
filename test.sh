set -e
swiftc -module-cache-path "$PWD/work/cache" Pressure.swift FeedbackEngine.swift Explore.swift Park.swift Ride.swift Arcade.swift School.swift Physics.swift SkateAudio.swift Tests.swift -o work/test
work/test
