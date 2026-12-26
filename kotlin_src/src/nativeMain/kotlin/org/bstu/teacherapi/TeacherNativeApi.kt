@file:OptIn(ExperimentalForeignApi::class, NativeRuntimeApi::class)

package org.bstu.teacherapi

import kotlinx.cinterop.ByteVar
import kotlinx.cinterop.CPointer
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.allocArray
import kotlinx.cinterop.free
import kotlinx.cinterop.nativeHeap
import kotlinx.cinterop.set
import kotlinx.cinterop.toKString
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import kotlin.experimental.ExperimentalNativeApi
import kotlin.native.CName
import kotlin.native.runtime.GC
import kotlin.native.runtime.NativeRuntimeApi

private val json = Json {
    encodeDefaults = true
    ignoreUnknownKeys = true
}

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
@CName("teacher_api_parse_teachers_json")
fun teacherApiParseTeachersJson(html: CPointer<ByteVar>?): CPointer<ByteVar> {
    val htmlStr = html?.toKString().orEmpty()
    val out = try {
        val teachers = LessonsParser().parseTeachers(htmlStr)
        json.encodeToString(teachers)
    } catch (e: Throwable) {
        println("[TeacherApi] teacher_api_parse_teachers_json error: ${e.message}")
        "[]"
    }
    val ptr = out.toNativeCString()
    GC.collect()
    return ptr
}

@OptIn(ExperimentalNativeApi::class)
@CName("teacher_api_parse_teacher_schedule_json")
fun teacherApiParseTeacherScheduleJson(html: CPointer<ByteVar>?): CPointer<ByteVar> {
    val htmlStr = html?.toKString().orEmpty()
    val out = try {
        val lessons = LessonsParser().parseLessonsFromHtml(htmlStr)
        json.encodeToString(lessons)
    } catch (e: Throwable) {
        println("[TeacherApi] teacher_api_parse_teacher_schedule_json error: ${e.message}")
        "[]"
    }
    val ptr = out.toNativeCString()
    GC.collect()
    return ptr
}

@OptIn(ExperimentalNativeApi::class)
@CName("teacher_api_init_teachers_info")
fun teacherApiInitTeachersInfo(teachersJson: CPointer<ByteVar>?) {
    val jsonStr = teachersJson?.toKString().orEmpty()
    try {
        TeacherInfoRepository.init(jsonStr)
    } catch (e: Throwable) {
        println("[TeacherApi] teacher_api_init_teachers_info error: ${e.message}")
    }
    GC.collect()
}

@OptIn(ExperimentalNativeApi::class)
@CName("teacher_api_get_teacher_info_json")
fun teacherApiGetTeacherInfoJson(teacherName: CPointer<ByteVar>?): CPointer<ByteVar> {
    val nameStr = teacherName?.toKString().orEmpty()
    val out = try {
        val info = TeacherInfoRepository.getTeacherInfo(nameStr)
        if (info != null) json.encodeToString(info) else ""
    } catch (e: Throwable) {
        println("[TeacherApi] teacher_api_get_teacher_info_json error: ${e.message}")
        ""
    }
    return out.toNativeCString()
}

@OptIn(ExperimentalNativeApi::class)
@CName("teacher_api_free_string")
fun teacherApiFreeString(ptr: CPointer<ByteVar>?) {
    if (ptr != null) {
        nativeHeap.free(ptr)
    }
}
