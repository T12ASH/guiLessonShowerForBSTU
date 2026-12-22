import kotlinx.serialization.Serializable

@Serializable
data class Lesson(
    val time: String,
    val nameOfLesson: String,
    val typeOfLesson: String,
    val dayOfLesson: String,
    val nameTeacher: String,
    val typeOfWeek: String,
    val classRoom: String
)


open class Schedule(){


    open fun showLessons(list: List<Lesson>){
        val groupedByDay = list.groupBy{it.dayOfLesson}
        var isNotEvenHaveEvenBrother = false
        for((day, lessons) in groupedByDay){
            println("$day:")

            for(leson in lessons){
                if(leson.typeOfWeek == "all"){
                    println("${leson.time} | ${leson.nameOfLesson} | ${leson.typeOfLesson} | ${leson.classRoom} | ${leson.nameTeacher}")
                    isNotEvenHaveEvenBrother = false
                }
                if((leson.typeOfWeek == "нечёт" || leson.typeOfWeek == "чет") && !isNotEvenHaveEvenBrother){
                    println("${leson.time} | ${leson.typeOfWeek} | ${leson.nameOfLesson} | ${leson.typeOfLesson} | ${leson.classRoom} |  ${leson.nameTeacher}")
                    isNotEvenHaveEvenBrother = true
                }
                if(isNotEvenHaveEvenBrother && leson.typeOfWeek == "чет"){
                    println("              |  ${leson.typeOfWeek}  | ${leson.nameOfLesson} | ${leson.typeOfLesson} | ${leson.classRoom} |  ${leson.nameTeacher}")
                    isNotEvenHaveEvenBrother = false
                }

            }
            println()
            println("---------------------------------------------------------------------------------------------------")
            println()
            isNotEvenHaveEvenBrother = false
        }
    }

    fun showTeachers(list: List<String>){
        for((num, teacher) in list.withIndex()){
            println("$num: $teacher")
        }
    }

}


/*
class InterestingThings(list: List<Lesson>): Schedule(list){
    fun sortBySomeKey(key: String, type: String): List<Lesson>?{
        when(type){
            "преподаватель" -> {
                val teacher = list.groupBy {it.nameTeacher}
                val result = teacher[key]
                return result
            }
            "название предмета" -> {
                val nameLes = list.groupBy{it.nameOfLesson}
                val result = nameLes[key]
                return result
            }
            else -> return emptyList()
        }
    }

    fun showSortedByKey(list: List<Lesson>?){
        if(list != null){
            for(leson in list){
                if(leson.typeOfWeek == "all"){
                    println("${leson.dayOfLesson} | ${leson.time} | ${leson.nameOfLesson} | ${leson.typeOfLesson} | ${leson.classRoom}")
                }
                if((leson.typeOfWeek == "нечёт" || leson.typeOfWeek == "чет")){
                    println("${leson.dayOfLesson} | ${leson.time} | ${leson.nameOfLesson} | ${leson.typeOfLesson} | ${leson.classRoom}")
                }
            }

        }
    }
}
 */