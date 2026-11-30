import XCTest
import SwiftTreeSitter
import TreeSitterTinoc

final class TreeSitterTinocTests: XCTestCase {
    func testCanLoadGrammar() throws {
        let parser = Parser()
        let language = Language(language: tree_sitter_tinoc())
        XCTAssertNoThrow(try parser.setLanguage(language),
                         "Error loading Tinoc grammar")
    }
}
