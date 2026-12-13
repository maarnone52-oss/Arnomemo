import os
import Testing
import ArnomemoDiagnostics
@testable import ARNOMEMO

@Suite("M00-P03 on-device logging adapter")
struct LoggingAdapterTests {
    @Test("Log levels map to unified logging types")
    func levelMapping() {
        #expect(OSLogEventLogger.osLogType(for: .debug).rawValue == OSLogType.debug.rawValue)
        #expect(OSLogEventLogger.osLogType(for: .info).rawValue == OSLogType.info.rawValue)
        #expect(OSLogEventLogger.osLogType(for: .notice).rawValue == OSLogType.default.rawValue)
        #expect(OSLogEventLogger.osLogType(for: .error).rawValue == OSLogType.error.rawValue)
        #expect(OSLogEventLogger.osLogType(for: .fault).rawValue == OSLogType.fault.rawValue)
    }

    @Test("Logging every level with public and private metadata does not crash")
    func logsWithoutCrashing() {
        let logger = OSLogEventLogger(subsystem: "it.arnone.arnomemo.tests")
        for level in LogLevel.allCases {
            logger.log(LogEvent(level: level, category: .app, name: "test.event",
                                metadata: ["code": .public("SCH-001"), "title": .private("hidden")]))
        }
    }
}
