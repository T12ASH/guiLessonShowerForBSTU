// by Eugeniusz Nowicki, 25.12.2026 18:38
// идея простая - хардкод список(иначе никак), нажимает на карточке пары на фамилию преподавателя и в окошке
// открывается инфа: Фамилия.И.О, мыло, кафедра




import kotlinx.serialization.decodeFromString
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import java.io.File

@Serializable
data class teacherInfo(
    val name: String,
    val email: String,
    val kafedra: String,
)


object teacherInfoShow {
    fun getTeacherInfo(fullName: String): teacherInfo? {
        // TODO: Enter path here:
        val file = File("")
        val json = file.readText()
        val lst = Json.decodeFromString<List<teacherInfo>>(json)
        val mapOfTechers = lst.associateBy { it.name }
        return mapOfTechers[fullName]
    }

}