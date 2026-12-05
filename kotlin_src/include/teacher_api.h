#ifndef TEACHER_API_H
#define TEACHER_API_H

#ifdef __cplusplus
extern "C" {
#endif

/**
 * Fetches and parses the list of teachers (Desktop: Linux/Windows/macOS via Ktor).
 * Returns a heap-allocated UTF-8 JSON array string, e.g. ["Иванов И. И.", ...].
 * The caller MUST free the returned pointer with teacher_api_free_string().
 */
char* teacher_api_get_teachers_json(const char* period, const char* faculty);

/**
 * Fetches and parses the schedule for a specific teacher (Desktop: Linux/Windows/macOS via Ktor).
 * Returns a heap-allocated UTF-8 JSON array of Lesson objects.
 * The caller MUST free the returned pointer with teacher_api_free_string().
 */
char* teacher_api_get_teacher_schedule_json(const char* period, const char* teacher_name);

/**
 * Parses teachers list from already-fetched HTML (used on Android with Qt/OpenSSL HTTPS).
 * Returns a heap-allocated UTF-8 JSON array string.
 * The caller MUST free the returned pointer with teacher_api_free_string().
 */
char* teacher_api_parse_teachers_json(const char* html);

/**
 * Parses teacher schedule from already-fetched HTML (used on Android with Qt/OpenSSL HTTPS).
 * Returns a heap-allocated UTF-8 JSON array of Lesson objects.
 * The caller MUST free the returned pointer with teacher_api_free_string().
 */
char* teacher_api_parse_teacher_schedule_json(const char* html);

/**
 * Frees a UTF-8 string allocated by teacher_api_* functions.
 */
void teacher_api_free_string(char* ptr);

#ifdef __cplusplus
}
#endif

#endif // TEACHER_API_H
