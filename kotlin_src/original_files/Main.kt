
fun main() {
   val lst = LessonsParser.parseTeachers(ScheduleHttpClient.getTeachers("2026-2027_1_1", ""))
   val clearList = LessonsParser.getClearTeachersName(lst)
   for(line in clearList){
      println(line)
   }
}