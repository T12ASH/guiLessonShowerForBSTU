import org.jetbrains.exposed.v1.core.Table
import org.jetbrains.exposed.v1.jdbc.Database
import org.jetbrains.exposed.v1.jdbc.SchemaUtils
import org.jetbrains.exposed.v1.jdbc.insert
import org.jetbrains.exposed.v1.jdbc.select
import org.jetbrains.exposed.v1.jdbc.transactions.transaction
import javax.security.auth.Subject
import org.jetbrains.exposed.v1.core.ResultRow
import org.jetbrains.exposed.v1.jdbc.exists
import org.jetbrains.exposed.v1.jdbc.selectAll
import org.jetbrains.exposed.v1.core.eq

data class Student(val name: String, val surname: String, val id: Int,)




object Subjects : Table("subjects") {
    val id = integer("id").autoIncrement()
    val name = varchar("name", 150).uniqueIndex()

    override val primaryKey = PrimaryKey(id)
}
object Students : Table("students") {
    val id = integer("id").autoIncrement()
    val surname = varchar("surname", 100)
    val firstName = varchar("first_name", 100)

    override val primaryKey = PrimaryKey(id)
}
object Lessons : Table("lessons") {
    val id = integer("id").autoIncrement()
    val subjectId = reference("subject_id", Subjects.id)

    // Дата в формате YYYY-MM-DD
    val date = varchar("date", 10)


    val lessonType = varchar("lesson_type", 50)
    val teacher = varchar("teacher", 150)
    val classroom = varchar("classroom", 50)

    override val primaryKey = PrimaryKey(id)
}
object Attendance : Table("attendance") {
    val id = integer("id").autoIncrement()
    val studentId = reference("student_id", Students.id)
    val lessonId = reference("lesson_id", Lessons.id)


    val status = varchar("status", 20).default("UNMARKED")

    init {
        uniqueIndex(studentId, lessonId)
    }

    override val primaryKey = PrimaryKey(id)
}



object AppDatabase{
    private val db by lazy {
        Database.connect(
            url = "jdbc:sqlite:starosta.db",
            driver = "org.sqlite.JDBC"
        )
    }


    fun init(){
        transaction(db){
            SchemaUtils.create(Subjects,
                Students,
                Lessons,
                Attendance)
        }
    }
}



object SubjectRepository{
    fun addSubject(subjectname: String){
        if(!ifSubjectExists(subjectname)){
            transaction {
            Subjects.insert {
                it[name] = subjectname
            }
        }
        }
        else{
            println("$subjectname already exists")
        }

    }

    fun getSubjects(): List<String>{
        return transaction {
            Subjects.selectAll().map { it[Subjects.name]
            }
        }
    }



    fun ifSubjectExists(subjectName: String): Boolean{
        return transaction {
            Subjects.selectAll().any { it[Subjects.name] == subjectName }
        }
    }
}


object StudentRepository{
    fun addStudent(_name: String, _surname: String){
        transaction {
            Students.insert {
                it[Students.firstName] = _name
                it[Students.surname] = _surname
            }
        }
    }


    fun getStudents(): List<Student>{
        return transaction {
            Students.selectAll().map{
                Student(id = it[Students.id], name = it[Students.firstName], surname = it[Students.surname],)
            }
        }
    }
    fun getStudentById(id: Int): Student?{
        return transaction {
            Students.selectAll().where{ Students.id eq id}.map {
                Student(
                    id = it[Students.id],
                    name = it[Students.firstName],
                    surname = it[Students.surname]
                )
            }.singleOrNull()
        }
    }
}