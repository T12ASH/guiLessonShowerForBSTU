import kotlinx.serialization.decodeFromString
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import java.io.File

class SaveToFile {
    fun saveToJson(lessons: List<Lesson>){
        val file = File("Schedule.json")
        file.writeText(Json.encodeToString(lessons))
    }

    fun loadFromJson(): List<Lesson>{
        val file = File("Schedule.json")
        val json = file.readText()
        return Json.decodeFromString<List<Lesson>>(json)
    }
}


