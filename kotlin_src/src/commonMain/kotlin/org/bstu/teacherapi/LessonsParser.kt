package org.bstu.teacherapi

import com.fleeksoft.ksoup.Ksoup

class LessonsParser {

    fun parseLessonsFromHtml(html: String): List<Lesson> {
        if (html.isBlank()) return emptyList()

        val list = mutableListOf<Lesson>()
        val doc = Ksoup.parse(html)
        val rows = doc.select("tr")

        var currentDay = ""
        var currentHour = ""
        var isThisTimeHaveTwoRowspan = false
        var timeForTwoRowspan = ""

        for (row in rows) {
            val dayCell = row.selectFirst(".daeweek")
            val time = row.selectFirst(".schtime")
            val les = row.selectFirst(".schname")
            val colForOneTime = time?.attr("rowspan")
            val teacher = row.selectFirst(".schteacher") ?: row.selectFirst(".schgroup")
            val classRoom = row.selectFirst(".schclass")

            if (dayCell != null) {
                currentDay = dayCell.text().trim()
                currentHour = ""
            }
            if (time != null) {
                currentHour = time.text().trim()
            }
            if (les != null) {
                val currentLesson = les.ownText().trim()
                val currentTeacher = teacher?.text()?.trim() ?: ""
                val currentClassRoom = classRoom?.text()?.trim() ?: ""
                val lessonType = les.selectFirst(".schtype")?.text()?.trim() ?: ""

                if (colForOneTime == "2") {
                    if (currentLesson.isNotBlank()) {
                        list.add(
                            Lesson(
                                time = currentHour,
                                nameOfLesson = currentLesson,
                                typeOfLesson = lessonType,
                                dayOfLesson = currentDay,
                                nameTeacher = currentTeacher,
                                typeOfWeek = "нечёт",
                                classRoom = currentClassRoom
                            )
                        )
                    }
                    timeForTwoRowspan = currentHour
                    isThisTimeHaveTwoRowspan = true
                } else if (isThisTimeHaveTwoRowspan) {
                    if (currentLesson.isNotBlank()) {
                        list.add(
                            Lesson(
                                time = timeForTwoRowspan,
                                nameOfLesson = currentLesson,
                                typeOfLesson = lessonType,
                                dayOfLesson = currentDay,
                                nameTeacher = currentTeacher,
                                typeOfWeek = "чет",
                                classRoom = currentClassRoom
                            )
                        )
                    }
                    timeForTwoRowspan = ""
                    isThisTimeHaveTwoRowspan = false
                } else if (currentLesson.isNotBlank()) {
                    list.add(
                        Lesson(
                            time = currentHour,
                            nameOfLesson = currentLesson,
                            typeOfLesson = lessonType,
                            dayOfLesson = currentDay,
                            nameTeacher = currentTeacher,
                            typeOfWeek = "all",
                            classRoom = currentClassRoom
                        )
                    )
                }
            }
        }
        return list
    }

    fun getClearTeachersName(rawName: String): String {
        return rawName
            .replace('_', ' ')
            .replace(Regex("\\s+"), " ")
            .trim()
    }

    fun parseTeachers(html: String): List<String> {
        if (html.isBlank()) return emptyList()

        val list = mutableListOf<String>()
        val seen = mutableSetOf<String>()
        val doc = Ksoup.parse(html)
        val options = doc.select("option")

        for (opt in options) {
            val raw = opt.attr("value").trim().ifEmpty { opt.text().trim() }
            if (raw.isEmpty() || raw.contains("Выберите", ignoreCase = true)) continue
            val clean = getClearTeachersName(raw)
            if (clean.isNotEmpty() && seen.add(clean)) {
                list.add(clean)
            }
        }
        return list.sorted()
    }
}
