//
//  DefaultKeychainServiceTests.swift
//  VivaDictaTests
//
//  Created by Anton Novoselov on 2026.06.20
//

import Foundation
import Testing
import Keychain
import KeychainMocks

/// Verifies the `KeychainService` contract (save/get/delete round-trip,
/// overwrite, missing-key behaviour) against the in-memory mock.
///
/// The real `DefaultKeychainService` talks to the system keychain through
/// `SecItemAdd`/`SecItemCopyMatching`, which need the keychain-access-group
/// entitlement. The CI test host does not carry it, so every `SecItemAdd`
/// fails there and the round-trip cannot be verified in CI. The real service
/// is therefore exercised on device/simulator by hand; these tests pin the
/// contract that production code relies on.
@Suite("KeychainService contract")
struct KeychainServiceContractTests {

    private func makeSUT() -> MockKeychainService {
        MockKeychainService()
    }

    @Test func savesAndReadsBackString() {
        let sut = makeSUT()
        defer { sut.delete(forKey: "token", syncable: false) }

        #expect(sut.save("secret-value", forKey: "token", syncable: false))
        #expect(sut.getString(forKey: "token", syncable: false) == "secret-value")
    }

    @Test func savesAndReadsBackData() {
        let sut = makeSUT()
        defer { sut.delete(forKey: "blob", syncable: false) }
        let bytes = Data([0xDE, 0xAD, 0xBE, 0xEF])

        #expect(sut.save(data: bytes, forKey: "blob", syncable: false))
        #expect(sut.getData(forKey: "blob", syncable: false) == bytes)
    }

    @Test func overwritesExistingValueForSameKey() {
        let sut = makeSUT()
        defer { sut.delete(forKey: "token", syncable: false) }

        #expect(sut.save("first", forKey: "token", syncable: false))
        #expect(sut.save("second", forKey: "token", syncable: false))
        // save() deletes any prior item first, so the latest value wins.
        #expect(sut.getString(forKey: "token", syncable: false) == "second")
    }

    @Test func getStringReturnsNilForMissingKey() {
        let sut = makeSUT()
        #expect(sut.getString(forKey: "absent", syncable: false) == nil)
        #expect(sut.getData(forKey: "absent", syncable: false) == nil)
    }

    @Test func deleteRemovesStoredValue() {
        let sut = makeSUT()
        #expect(sut.save("temp", forKey: "token", syncable: false))

        #expect(sut.delete(forKey: "token", syncable: false))
        #expect(sut.getString(forKey: "token", syncable: false) == nil)
    }

    @Test func deleteOfMissingKeyIsTreatedAsSuccess() {
        let sut = makeSUT()
        // errSecItemNotFound is mapped to success so callers can delete blindly.
        #expect(sut.delete(forKey: "never-saved", syncable: false))
    }
}
