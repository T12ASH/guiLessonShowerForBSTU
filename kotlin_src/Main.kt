
fun main() {
   AppDatabase.init()

   SubjectRepository.addSubject("ООП")
   SubjectRepository.addSubject("Вычислительная математика")
   println(SubjectRepository.getSubjects())
   StudentRepository.addStudent("Егор", "КостенкоПИдорас")
   StudentRepository.addStudent("Иван", "Иванов")
   println(StudentRepository.getStudents())
}