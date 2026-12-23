import Darwin

@main
struct InvoiceValidationCheck {
    /// The figures in the invoice that "Load Sample Invoice" inserts.
    static let sampleInvoice: [String: Any] = [
        "lineItems": [["amount": 5_000.0], ["amount": 5_000.0], ["amount": 1_500.0], ["amount": 1_200.0]],
        "subtotal": 12_700.0,
        "discountAmount": 1_270.0,
        "taxRate": 7.25,
        "taxAmount": 828.68,
        "total": 12_258.68
    ]

    static func main() {
        // The model reads the discount as printed on the invoice, "-$1,270.00".
        var negativeDiscount = sampleInvoice
        negativeDiscount["discountAmount"] = -1_270.0

        var wrongTotal = sampleInvoice
        wrongTotal["total"] = 12_528.68

        expect(InvoiceSchemas.validateInvoiceTotals(sampleInvoice), "All calculations are correct")
        expect(InvoiceSchemas.validateInvoiceTotals(negativeDiscount), "All calculations are correct")
        expect(
            InvoiceSchemas.validateInvoiceTotals(wrongTotal),
            "Total calculation error: expected 12258.68, got 12528.68"
        )
        print("Invoice validation accepts the sample invoice and rejects a wrong total")
    }

    static func expect(_ actual: String, _ expected: String) {
        guard actual == expected else {
            print("error: expected \"\(expected)\", got \"\(actual)\"")
            exit(1)
        }
    }
}
