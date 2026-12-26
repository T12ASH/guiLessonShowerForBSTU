#ifndef TEACHER_API_H
#define TEACHER_API_H

#ifdef __cplusplus
extern "C" {
#endif

/**
 * Parses teachers list from fetched HTML (used on all platforms with Qt QNetworkAccessManager).
 * Returns a heap-allocated UTF-8 JSON array string, e.g. ["Иванов И. И.", ...].
 * The caller MUST free the returned pointer with teacher_api_free_string().
 */
char* teacher_api_parse_teachers_json(const char* html);

/**
 * Parses teacher schedule from fetched HTML (used on all platforms with Qt QNetworkAccessManager).
 * Returns a heap-allocated UTF-8 JSON array of Lesson objects.
 * The caller MUST free the returned pointer with teacher_api_free_string().
 */
char* teacher_api_parse_teacher_schedule_json(const char* html);

/**
 * Initializes the in-memory teacher directory from teachers.json contents (call once at startup).
 */
void teacher_api_init_teachers_info(const char* teachers_json);

/**
 * Looks up teacher contact info (name, email, kafedra) from the initialized directory.
 * Returns a heap-allocated UTF-8 JSON object string, or empty string "" if not found.
 * The caller MUST free the returned pointer with teacher_api_free_string().
 */
char* teacher_api_get_teacher_info_json(const char* teacher_name);

/**
 * Frees a UTF-8 string allocated by teacher_api_* functions.
 */
void teacher_api_free_string(char* ptr);

#ifdef __cplusplus
}
#endif

#endif // TEACHER_API_H
