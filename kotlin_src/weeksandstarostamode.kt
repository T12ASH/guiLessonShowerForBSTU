import java.time.*
import java.time.temporal.ChronoUnit
import java.time.temporal.TemporalAdjusters






data class LessonWithDate(
    val lesson: Lesson,
    val date: LocalDate,
    val type: String,
)





class WeekType{
    val firstSemestrStart = LocalDate.of(LocalDate.now().year,9,1)
    val firstSemestrMonday = firstSemestrStart.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY))


    val secondSemestrStart = LocalDate.of(LocalDate.now().year,2,1)
    val secondSemestrMonday = secondSemestrStart.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY))


    fun getWeekType(date: LocalDate): String{
        val days = ChronoUnit.DAYS.between(firstSemestrMonday, date)
        val weeks = ((days /7) + 1).toInt()
        if(weeks % 2 == 0){
            return "чет"
        }
        else{
            return "нечёт"
        }
    }

    fun whatSemestrIsThis(): Int{
        val mounth = LocalDate.now().monthValue
        if(mounth in 9..12){
            return 1
        }
        else{
            return 2
        }
    }

    // генератор дат по названию предмета
    fun allTimeOfSubject(lessons: List<Lesson>, name: String): List<LessonWithDate>{
        val dates = mutableListOf<LessonWithDate>()
        val pary = lessons.filter{it.nameOfLesson == name}
        println(pary)
        val start = firstSemestrStart
        val end = when(whatSemestrIsThis()){
            1 -> LocalDate.of(LocalDate.now().year,9,1)
            2-> LocalDate.of(LocalDate.now().year,2,1)
            else -> LocalDate.of(LocalDate.now().year,9,1)
        }
        var current = start

        while(!current.isAfter(end)){

                for(les in pary) {
                    val week = getWeekType(current)

                    val isCorrectDay = when (les.dayOfLesson) {
                        "Понедельник" -> current.dayOfWeek == DayOfWeek.MONDAY
                        "Вторник" -> current.dayOfWeek == DayOfWeek.TUESDAY
                        "Среда" -> current.dayOfWeek == DayOfWeek.WEDNESDAY
                        "Четверг" -> current.dayOfWeek == DayOfWeek.THURSDAY
                        "Пятница" -> current.dayOfWeek == DayOfWeek.FRIDAY
                        "Суббота" -> current.dayOfWeek == DayOfWeek.SATURDAY
                        "Воскресенье" -> current.dayOfWeek == DayOfWeek.SUNDAY
                        else -> false
                    }
                    val isCorrectWeek = les.typeOfWeek == week || les.typeOfWeek == "all"

                    if (isCorrectDay && isCorrectWeek) {
                        dates.add(LessonWithDate(les, current, les.typeOfLesson))
                    }


                }
            current = current.plusDays(1)
        }

    return dates
    }
    // получаем название всех прдеметов из группы
    fun getAllGroupeSubjectsFromList(lst: List<Lesson>): List<String> {
        val subjects = mutableListOf<String>()
        lst.forEach { les -> subjects.add(les.nameOfLesson) }
        println(subjects)
        val fsdg = subjects.distinct()
        return fsdg
    }
}