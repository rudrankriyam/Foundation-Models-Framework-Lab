//
//  InvoiceProcessingSchemaHelpers.swift
//  FoundationLab
//
//  Created by Rudrank Riyam on 27/10/2025.
//

import Foundation
import FoundationModels

extension InvoiceProcessingSchemaView {
    var exampleCode: String {
        """
        // Complex invoice processing with nested schemas

        // Define a reusable address schema
        let addressSchema = DynamicGenerationSchema(
            name: "Address",
            properties: [
                .init(name: "company", schema: .init(type: String.self)),
                .init(name: "street", schema: .init(type: String.self)),
                .init(name: "city", schema: .init(type: String.self)),
                .init(name: "state", schema: .init(type: String.self)),
                .init(name: "zipCode", schema: .init(type: String.self))
            ]
        )

        // Line item schema with amounts
        let lineItemSchema = DynamicGenerationSchema(
            name: "LineItem",
            properties: [
                .init(name: "description", schema: .init(type: String.self)),
                .init(name: "quantity", schema: .init(type: Double.self)),
                .init(name: "unitPrice", schema: .init(type: Double.self)),
                .init(name: "amount", schema: .init(type: Double.self))
            ]
        )

        // Main invoice schema refers to the others by name
        let invoiceSchema = DynamicGenerationSchema(
            name: "Invoice",
            properties: [
                .init(name: "invoiceNumber", schema: .init(type: String.self)),
                .init(name: "seller", schema: .init(referenceTo: "Address")),
                .init(name: "buyer", schema: .init(referenceTo: "Address")),
                .init(name: "lineItems", schema: .init(arrayOf: .init(referenceTo: "LineItem"))),
                .init(name: "subtotal", schema: .init(type: Double.self)),
                .init(name: "taxAmount", schema: .init(type: Double.self), isOptional: true),
                .init(name: "total", schema: .init(type: Double.self))
            ]
        )

        let schema = try GenerationSchema(
            root: invoiceSchema,
            dependencies: [addressSchema, lineItemSchema]
        )

        let response = try await session.respond(to: invoiceText, schema: schema)
        let total = try response.content.value(Double.self, forProperty: "total")
        """
    }
}
