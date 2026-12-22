
import org.jsoup.Jsoup
import java.io.File

object LessonsParser{

    fun parseLessonsFromHtml(html: String): List<Lesson> {
        val list = mutableListOf<Lesson>()
        val doc = Jsoup.parse(html)
        val rows = doc.select("tr")
        var currentDay = ""
        var currentHour = ""
        var isThisTimeHaveTwoRowspan = false
        var timeForTwoRowspan = ""

        for(row in rows) {
            val dayCell = row.selectFirst(".daeweek")
            val time = row.selectFirst(".schtime")
            val les = row.selectFirst(".schname")
            val colForOneTime = time?.attr("rowspan")
            val teacher = row.selectFirst(".schteacher")
            val classRoom = row.selectFirst(".schclass")

            if (dayCell != null) {
                currentDay = dayCell.text()
                currentHour = ""
            }
            if (time != null) {
                currentHour = time.text()
            }
            if (les != null) {
                val currentLesson = les.ownText().trim()
                val currentTeacher = teacher?.text() ?: ""
                val currentClassRoom = classRoom?.text() ?: ""
                val lessonType = les.selectFirst(".schtype")?.text() ?: ""

                if (colForOneTime == "2") {
                    if (currentLesson.isNotBlank()) {
                        list.add(
                            Lesson(
                                currentHour,
                                currentLesson,
                                lessonType,
                                currentDay,
                                currentTeacher,
                                "нечёт",
                                currentClassRoom
                            )
                        )

                        timeForTwoRowspan = currentHour
                        isThisTimeHaveTwoRowspan = true
                    }
                } else if (isThisTimeHaveTwoRowspan) {
                    if (currentLesson.isNotBlank()) {
                        list.add(
                            Lesson(
                                timeForTwoRowspan,
                                currentLesson,
                                lessonType,
                                currentDay,
                                currentTeacher,
                                "чет",
                                currentClassRoom
                            )
                        )
                    }

                    timeForTwoRowspan = ""
                    isThisTimeHaveTwoRowspan = false
                } else if (currentLesson.isNotBlank()) {
                    list.add(
                        Lesson(
                            currentHour,
                            currentLesson,
                            lessonType,
                            currentDay,
                            currentTeacher,
                            "all",
                            currentClassRoom
                        )
                    )
                }
            }
        }
        return list
        }


    fun parseTeachers(html: String): List<String> {
        val list = mutableListOf<String>()
        val doc = Jsoup.parse(html)
        val selec = doc.select("option")
        for(line in selec){
            val sd = line.attr("value")
            list.add(sd)
        }
        return list
    }

    fun getClearTeachersName(list: List<String>): List<String>{
        val clearList = mutableListOf<String>()
        for(line in list){
            if(line.isNotBlank()){
            val spl = line.split("_")
            clearList.add("${spl[0]} ${spl[1]} ${spl[2]}")
            }
        }
        return clearList
    }
}



