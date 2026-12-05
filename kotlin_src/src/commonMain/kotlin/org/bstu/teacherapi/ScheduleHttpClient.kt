package org.bstu.teacherapi

import io.ktor.client.HttpClient
import io.ktor.client.request.forms.submitForm
import io.ktor.client.statement.bodyAsText
import io.ktor.http.Parameters
import io.ktor.http.userAgent

class ScheduleHttpClient {
    private val client = HttpClient()
    private val bryanskUrl = "https://www.tu-bryansk.ru/education/schedule/schedule.ajax.php"

    suspend fun getTeacherSchedule(period: String, teacherName: String): String {
        return try {
            client.submitForm(
                url = bryanskUrl,
                formParameters = Parameters.build {
                    append("namedata", "schedule")
                    append("period", period)
                    append("teacher", teacherName)
                }
            ) {
                userAgent("Mozilla/5.0 (BSTUcurriculum Native)")
            }.bodyAsText()
        } catch (e: Throwable) {
            println("[TeacherApi] getTeacherSchedule error: ${e.message}")
            ""
        }
    }

    suspend fun getTeachers(period: String, faculty: String = ""): String {
        return try {
            client.submitForm(
                url = bryanskUrl,
                formParameters = Parameters.build {
                    append("namedata", "group")
                    append("faculty", faculty)
                    append("period", period)
                    append("form", "teacher")
                }
            ) {
                userAgent("Mozilla/5.0 (BSTUcurriculum Native)")
            }.bodyAsText()
        } catch (e: Throwable) {
            println("[TeacherApi] getTeachers error: ${e.message}")
            ""
        }
    }

    fun close() {
        client.close()
    }
}
