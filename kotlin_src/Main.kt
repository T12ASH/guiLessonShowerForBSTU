
fun main() {
    val httpClient = ScheduleHttpClient()
    val parser = LessonsParser()
    val scd = Schedule()
    val stf = SaveToFile()
    var currentPeriod = ""

    println("Enter Period:")
    currentPeriod = readln()

    println("Enter method:")
    println("1. I enter teacher name by myself")
    println("2. I want all names")
    when(readln()){
        "1" -> {
            var nametec = readln()
            scd.showLessons(parser.parseLessonsFromHtml(httpClient.getTeacherSchedule(currentPeriod, nametec)))
            stf.saveToJson(parser.parseLessonsFromHtml(httpClient.getTeacherSchedule(currentPeriod, nametec)))
        }
        "2" -> {
            val spisok = parser.parseTeachers(httpClient.getTeachers(currentPeriod, ""))
            scd.showTeachers(spisok)
            println("Choose teacher(number): ")
            val chs = readln().toInt()
            scd.showLessons(parser.parseLessonsFromHtml(httpClient.getTeacherSchedule(currentPeriod, spisok[chs])))
        }
    }

    scd.showLessons(stf.loadFromJson())


}