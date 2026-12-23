//
//  ErrorRecoveryResult.swift
//  FoundationLab
//

struct ErrorRecoveryResult: Equatable, Sendable {
    let errorName: String
    let details: String
    let recovery: String
    let response: String
}
