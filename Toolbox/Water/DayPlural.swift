import Foundation

/// Whether the day label takes the singular. French counts zero with the
/// singular ("0 sur 0 jour"); German, English and Spanish use the plural from
/// zero upwards ("0 von 0 Tagen", "0 of 0 days", "0 de 0 días").
func dayCountIsSingular(
    _ count: Int,
    language: String? = Locale.current.language.languageCode?.identifier
) -> Bool {
    if count == 0 {
        return language == "fr"
    }
    return count == 1
}
