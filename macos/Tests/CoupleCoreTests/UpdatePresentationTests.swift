import XCTest

@testable import LittleHeartsCore

final class UpdatePresentationTests: XCTestCase {
    func testAvailableAndDownloadingActions() {
        let available = UpdatePresentation.available("1.1.0")
        XCTAssertEqual(available.message, "Version 1.1.0 is available.")
        XCTAssertTrue(available.offersUpdate)
        XCTAssertFalse(available.offersCancel)
        let downloading = UpdatePresentation.downloading
        XCTAssertTrue(downloading.offersCancel)
        XCTAssertTrue(downloading.showsProgress)
        XCTAssertTrue(UpdatePresentation.installing.showsProgress)
        XCTAssertFalse(UpdatePresentation.installing.offersCancel)
    }

    func testUpToDateAndFailure() {
        XCTAssertEqual(UpdatePresentation.upToDate("Little Hearts").message, "Little Hearts is up to date.")
        let failure = UpdatePresentation.failed("Could not update.")
        XCTAssertTrue(failure.offersReleaseLink)
        XCTAssertFalse(failure.offersUpdate)
    }
}
