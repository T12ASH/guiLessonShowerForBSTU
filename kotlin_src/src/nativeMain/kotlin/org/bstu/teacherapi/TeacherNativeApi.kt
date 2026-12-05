@file:OptIn(ExperimentalForeignApi::class)

package org.bstu.teacherapi

import kotlinx.cinterop.ByteVar
import kotlinx.cinterop.CPointer
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.allocArray
import kotlinx.cinterop.free
import kotlinx.cinterop.nativeHeap
import kotlinx.cinterop.set
import kotlinx.cinterop.toKString
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import kotlin.experimental.ExperimentalNativeApi
import kotlin.native.CName

private val json = Json { encodeDefaults = true }

private fun String.toNativeCString(): CPointer<ByteVar> {
    val bytes = encodeToByteArray()
    val ptr = nativeHeap.allocArray<ByteVar>(bytes.size + 1)
    for (i in bytes.indices) {
        ptr[i] = bytes[i]
    }
    ptr[bytes.size] = 0
    return ptr
}

@OptIn(ExperimentalNativeApi::class)
@CName("teacher_api_get_teachers_json")
fun teacherApiGetTeachersJson(
    period: CPointer<ByteVar>?,
    faculty: CPointer<ByteVar>?
): CPointer<ByteVar> {
    val periodStr = period?.toKString().orEmpty()
    val facultyStr = faculty?.toKString().orEmpty()

    val teachers = runBlocking {
        val client = ScheduleHttpClient()
        try {
            val html = client.getTeachers(periodStr, facultyStr)
            LessonsParser().parseTeachers(html)
        } catch (e: Throwable) {
            println("[TeacherApi] teacher_api_get_teachers_json error: ${e.message}")
            emptyList()
        } finally {
            client.close()
        }
    }

    return json.encodeToString(teachers).toNativeCString()
}

@OptIn(ExperimentalNativeApi::class)
@CName("teacher_api_get_teacher_schedule_json")
fun teacherApiGetTeacherScheduleJson(
    period: CPointer<ByteVar>?,
    teacherName: CPointer<ByteVar>?
): CPointer<ByteVar> {
    val periodStr = period?.toKString().orEmpty()
    val teacherStr = teacherName?.toKString().orEmpty()

    val lessons = runBlocking {
        val client = ScheduleHttpClient()
        try {
            val html = client.getTeacherSchedule(periodStr, teacherStr)
            LessonsParser().parseLessonsFromHtml(html)
        } catch (e: Throwable) {
            println("[TeacherApi] teacher_api_get_teacher_schedule_json error: ${e.message}")
            emptyList()
        } finally {
            client.close()
        }
    }

    return json.encodeToString(lessons).toNativeCString()
}

@OptIn(ExperimentalNativeApi::class)
@CName("teacher_api_parse_teachers_json")
fun teacherApiParseTeachersJson(html: CPointer<ByteVar>?): CPointer<ByteVar> {
    val htmlStr = html?.toKString().orEmpty()
    val teachers = try {
        LessonsParser().parseTeachers(htmlStr)
    } catch (e: Throwable) {
        println("[TeacherApi] teacher_api_parse_teachers_json error: ${e.message}")
        emptyList()
    }
    return json.encodeToString(teachers).toNativeCString()
}

@OptIn(ExperimentalNativeApi::class)
@CName("teacher_api_parse_teacher_schedule_json")
fun teacherApiParseTeacherScheduleJson(html: CPointer<ByteVar>?): CPointer<ByteVar> {
    val htmlStr = html?.toKString().orEmpty()
    val lessons = try {
        LessonsParser().parseLessonsFromHtml(htmlStr)
    } catch (e: Throwable) {
        println("[TeacherApi] teacher_api_parse_teacher_schedule_json error: ${e.message}")
        emptyList()
    }
    return json.encodeToString(lessons).toNativeCString()
}

@OptIn(ExperimentalNativeApi::class)
@CName("teacher_api_free_string")
fun teacherApiFreeString(ptr: CPointer<ByteVar>?) {
    if (ptr != null) {
        nativeHeap.free(ptr)
    }
}
