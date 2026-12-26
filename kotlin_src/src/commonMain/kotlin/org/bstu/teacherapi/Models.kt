package org.bstu.teacherapi

import kotlinx.serialization.Serializable

@Serializable
data class Lesson(
    val time: String = "",
    val nameOfLesson: String = "",
    val typeOfLesson: String = "",
    val dayOfLesson: String = "",
    val nameTeacher: String = "",
    val typeOfWeek: String = "",
    val classRoom: String = ""
)

@Serializable
data class TeacherInfo(
    val name: String = "",
    val email: String = "",
    val kafedra: String = ""
)
