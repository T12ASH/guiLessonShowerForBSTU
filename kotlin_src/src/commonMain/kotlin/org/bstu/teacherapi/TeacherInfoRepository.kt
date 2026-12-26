package org.bstu.teacherapi

import kotlinx.serialization.json.Json

object TeacherInfoRepository {
    private val json = Json { ignoreUnknownKeys = true }

    private var cachedList: List<TeacherInfo> = emptyList()
    private var cachedExactMap: Map<String, TeacherInfo> = emptyMap()
    private var cachedNormalizedMap: Map<String, TeacherInfo> = emptyMap()
    private var cachedCompactMap: Map<String, TeacherInfo> = emptyMap()

    private val titlePrefixes = listOf(
        "проф.", "профессор",
        "доц.", "доцент",
        "ст.преп.", "ст. преп.", "старший преподаватель",
        "преп.", "преподаватель",
        "асс.", "ассистент",
        "зав.каф.", "зав. каф.", "зав. кафедрой",
        "к.т.н.", "д.т.н.", "к.ф.-м.н.", "д.ф.-м.н.", "к.э.н.", "д.э.н."
    )

    fun init(teachersJson: String) {
        val parsed = try {
            if (teachersJson.isBlank()) emptyList()
            else json.decodeFromString<List<TeacherInfo>>(teachersJson)
        } catch (_: Throwable) {
            emptyList()
        }
        cachedList = parsed

        val exact = HashMap<String, TeacherInfo>(parsed.size)
        val norm = HashMap<String, TeacherInfo>(parsed.size)
        val compact = HashMap<String, TeacherInfo>(parsed.size)

        for (info in parsed) {
            val trimmed = info.name.trim()
            if (trimmed.isEmpty()) continue
            exact[trimmed] = info
            val n = normalizeName(trimmed)
            if (n.isNotEmpty() && !norm.containsKey(n)) {
                norm[n] = info
            }
            val c = compactKey(trimmed)
            if (c.isNotEmpty() && !compact.containsKey(c)) {
                compact[c] = info
            }
        }
        cachedExactMap = exact
        cachedNormalizedMap = norm
        cachedCompactMap = compact
    }

    private fun stripTitles(raw: String): String {
        var s = raw.trim().replace('_', ' ').replace('ё', 'е').replace('Ё', 'Е')
        var changed = true
        while (changed) {
            changed = false
            val lower = s.lowercase()
            for (prefix in titlePrefixes) {
                if (lower.startsWith(prefix)) {
                    s = s.substring(prefix.length).trimStart(' ', '.', ',', '-')
                    changed = true
                    break
                }
            }
        }
        return s.trim()
    }

    private fun normalizeName(raw: String): String {
        val cleaned = stripTitles(raw).lowercase()
        val sb = StringBuilder(cleaned.length)
        var lastWasSpace = false
        for (ch in cleaned) {
            when {
                ch.isLetterOrDigit() || ch == '-' -> {
                    sb.append(ch)
                    lastWasSpace = false
                }
                ch == '.' || ch.isWhitespace() -> {
                    if (!lastWasSpace && sb.isNotEmpty()) {
                        sb.append(' ')
                        lastWasSpace = true
                    }
                }
            }
        }
        return sb.toString().trim()
    }

    private fun compactKey(raw: String): String {
        val cleaned = stripTitles(raw).lowercase()
        val sb = StringBuilder(cleaned.length)
        for (ch in cleaned) {
            if (ch.isLetterOrDigit()) {
                sb.append(ch)
            }
        }
        return sb.toString()
    }

    fun getTeacherInfo(queryName: String): TeacherInfo? {
        if (queryName.isBlank() || cachedList.isEmpty()) return null

        val trimmed = queryName.trim()
        cachedExactMap[trimmed]?.let { return it }

        val candidates = mutableListOf(trimmed)
        if (trimmed.contains(',')) {
            candidates.addAll(trimmed.split(',').map { it.trim() }.filter { it.isNotEmpty() })
        }
        if (trimmed.contains(';')) {
            candidates.addAll(trimmed.split(';').map { it.trim() }.filter { it.isNotEmpty() })
        }

        for (candidate in candidates) {
            cachedExactMap[candidate]?.let { return it }
            val norm = normalizeName(candidate)
            if (norm.isNotEmpty()) {
                cachedNormalizedMap[norm]?.let { return it }
            }
            val comp = compactKey(candidate)
            if (comp.isNotEmpty()) {
                cachedCompactMap[comp]?.let { return it }
            }
        }

        val normQuery = normalizeName(candidates.first())
        if (normQuery.length >= 3) {
            val queryTokens = normQuery.split(' ').filter { it.isNotEmpty() }
            val surname = queryTokens.firstOrNull().orEmpty()
            if (surname.length >= 3) {
                for (info in cachedList) {
                    val infoNorm = normalizeName(info.name)
                    if (infoNorm == normQuery || infoNorm.startsWith(normQuery) || normQuery.startsWith(infoNorm)) {
                        return info
                    }
                }
                val surnameMatches = cachedList.filter { info ->
                    normalizeName(info.name).split(' ').firstOrNull() == surname
                }
                if (surnameMatches.size == 1) {
                    return surnameMatches.first()
                }
            }
        }

        return null
    }
}
