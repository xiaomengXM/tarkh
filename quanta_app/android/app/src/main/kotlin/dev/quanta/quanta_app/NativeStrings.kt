package dev.quanta.quanta_app

internal class NativeStrings {
    @Volatile
    var language: String = "zh"
        set(value) {
            field = when (value.lowercase(java.util.Locale.ROOT).replace('_', '-').substringBefore('-')) {
                "fr" -> "fr"
                "en" -> "en"
                else -> "zh"
            }
        }

    val localeTag: String get() = when (language) {
        "zh" -> "zh-CN"
        "fr" -> "fr-FR"
        else -> "en-US"
    }

    fun text(english: String, frenchText: String, chinese: String): String = when (language) {
        "fr" -> frenchText
        "zh" -> chinese
        else -> english
    }
}
