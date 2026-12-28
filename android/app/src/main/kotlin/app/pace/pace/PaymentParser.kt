package app.pace.pace

import java.util.Locale

data class ParsedPayment(
    val title: String,
    val amount: Double,
    val isIncome: Boolean,
    val currencyHint: String?
)

/**
 * Pure on-device regex parser for bank, wallet, and payment notifications.
 * Zero network, zero external dependencies.
 */
object PaymentParser {

    private val incomeKeywords = listOf(
        "received", "credited", "deposited", "refund", "cashback",
        "salary", "sent you", "paid you", "incoming", "top-up", "topup"
    )

    private val expenseKeywords = listOf(
        "spent", "paid", "debited", "charged", "purchase", "purchased",
        "sent", "transferred", "withdrew", "withdrawal", "payment of",
        "transaction of", "card ending", "at ", "to "
    )

    private val noiseKeywords = listOf(
        "otp", "one-time", "verification code", "security code", "passcode",
        "login", "sign in", "reminder", "due in", "statement ready", "promo",
        "discount", "offer", "win ", "free ", "earn up to"
    )

    // Matches: $12.50, € 20, £9.99, Rs. 1,250, Rs 450, PKR 2,400, USD 14.50, AED 80, etc.
    private val currencyAmountRegex = Regex(
        """(?i)(?:(USD|EUR|GBP|PKR|INR|AED|SAR|CAD|AUD|JPY|CHF|Rs\.?|US\$|C\$|A\$|[\$€£¥₹])\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?))|(?:([0-9][0-9,]*(?:\.[0-9]{1,2})?)\s*(USD|EUR|GBP|PKR|INR|AED|SAR|CAD|AUD|JPY|CHF))"""
    )

    private val merchantAtRegex = Regex(
        """(?i)\b(?:at|to|from)\s+([A-Za-z0-9][A-Za-z0-9 '&._-]{1,36}?)(?:\s+(?:on|using|via|with|for|bal|balance|card|ref|txn|available)\b|[.,;\n]|$)"""
    )

    fun parse(title: String, text: String): ParsedPayment? {
        val combined = "$title $text".trim()
        if (combined.length < 4) return null
        val lower = combined.lowercase(Locale.US)

        if (noiseKeywords.any { lower.contains(it) }) return null

        val isIncome = incomeKeywords.any { lower.contains(it) }
        val isExpense = expenseKeywords.any { lower.contains(it) }
        if (!isIncome && !isExpense) return null

        val match = currencyAmountRegex.find(combined) ?: return null
        val rawCurrency = (match.groupValues[1].ifEmpty { match.groupValues[4] }).trim()
        val rawAmount = (match.groupValues[2].ifEmpty { match.groupValues[3] })
            .replace(",", "")
            .trim()
        val amount = rawAmount.toDoubleOrNull() ?: return null
        if (amount <= 0.0 || amount > 10_000_000.0) return null

        val merchant = extractMerchant(title, text)
        val currencyHint = normalizeCurrency(rawCurrency)

        return ParsedPayment(
            title = merchant,
            amount = amount,
            isIncome = isIncome && !lower.contains("paid at") && !lower.contains("spent at"),
            currencyHint = currencyHint
        )
    }

    private fun extractMerchant(title: String, text: String): String {
        val m = merchantAtRegex.find("$title. $text")
            ?: merchantAtRegex.find(text)
        if (m != null) {
            val cleaned = m.groupValues[1]
                .replace(Regex("""\s+"""), " ")
                .trim(' ', '.', ',', '-', ':', ';')
            if (cleaned.length >= 2) {
                return cleaned.take(36)
            }
        }
        val cleanTitle = title
            .replace(Regex("""(?i)^(payment|transaction|alert|debit|credit)\s*[:\-]?\s*"""), "")
            .trim()
        return if (cleanTitle.length in 2..36) cleanTitle else "Payment"
    }

    private fun normalizeCurrency(raw: String): String? {
        return when (raw.uppercase(Locale.US).replace(".", "")) {
            "$", "US$", "USD" -> "USD"
            "€", "EUR" -> "EUR"
            "£", "GBP" -> "GBP"
            "RS", "PKR" -> "PKR"
            "₹", "INR" -> "INR"
            "AED" -> "AED"
            "SAR" -> "SAR"
            "C$", "CAD" -> "CAD"
            "A$", "AUD" -> "AUD"
            "¥", "JPY" -> "JPY"
            "CHF" -> "CHF"
            else -> null
        }
    }
}
