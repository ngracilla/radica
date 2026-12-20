//
//  RadicaTests.swift
//  RadicaTests
//
//  Created by Nick Gracilla on 2026-12-20.
//

import Foundation
import Testing
@testable import Radica

struct RadicaTests {

    @Test func appIsNamedRadica() {
        let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String
        #expect(name == "Radica")
    }

}
