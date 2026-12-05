import okhttp3.*
import java.io.IOException

class ScheduleHttpClient{
    private val client = OkHttpClient()
    private val bryanskUrl = "https://www.tu-bryansk.ru/education/schedule/schedule.ajax.php"

        //отправка запроса на сайт и получения ответа!
    fun fetchSchedule(group: String, period: String): String {
        try {
            val body = FormBody.Builder()
                .add("namedata", "schedule")
                .add("group", group)
                .add("period", period)
                .add("form", "очная")
                .build()

            val req = Request.Builder()
                .url(bryanskUrl)
                .post(body)
                .build()

            client.newCall(req).execute().use { response -> return response.body.string()}
        }
        catch(e: IOException){
            return ""
        }
    }



    fun getTeacherSchedule(period: String, teacherName: String): String {
        try {
            val body = FormBody.Builder()
                .add("namedata", "schedule")
                .add("period", period)
                .add("teacher", teacherName)
                .build()

            val req = Request.Builder()
                .url(bryanskUrl)
                .post(body)
                .build()

            client.newCall(req).execute().use { response -> return response.body.string() }
        }
        catch(e: IOException){
            return ""
        }
    }


    fun getTeachers(period: String, faculty: String): String{
        try {
            val body = FormBody.Builder()
                .add("namedata", "group")
                .add("faculty", faculty)
                .add("period", period)
                .add("form", "teacher")
                .build()
            val req = Request.Builder()
                .url(bryanskUrl)
                .post(body)
                .build()
            client.newCall(req).execute().use { response -> return response.body.string() }
        }
        catch(e: IOException){
            return ""
        }
    }
}
