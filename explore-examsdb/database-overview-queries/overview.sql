USE ExamsSystem;
GO

-- Admin views
SELECT * FROM dbo.v_adm_SystemActivitySummary; -- Total students, instructors, courses, exams, departments, tracks
SELECT * FROM dbo.v_adm_DatabaseUsageStatistics ORDER BY Category, StatisticType; -- Usage stats of the db
SELECT TOP 20 * FROM dbo.v_adm_AllUsers ORDER BY UserID DESC; -- All users
SELECT TOP 10 * FROM dbo.v_adm_AllManager ORDER BY UserID DESC; -- All managers
SELECT TOP 10 * FROM dbo.v_adm_AllInstructor ORDER BY UserID DESC; -- All instructors
SELECT TOP 10 * FROM dbo.v_adm_AllStudent ORDER BY UserID DESC; -- All students
GO

-- Manager views
SELECT * FROM dbo.v_man_Branches ORDER BY BranchID; -- All branches
SELECT * FROM dbo.v_man_Intakes ORDER BY IntakeID; -- All intakes
SELECT * FROM dbo.v_man_StudentsPerTrackBranch ORDER BY BranchName, TrackName; -- Student count per track/branch
SELECT * FROM dbo.v_man_TrackPerformanceSummary ORDER BY TrackName; -- Average/min/max score per track
SELECT TOP 20 * FROM dbo.v_man_StudentPerformanceRanking ORDER BY RankPosition; -- Top ranked students
SELECT * FROM dbo.v_man_IntakeDistribution ORDER BY IntakeNum; -- Students per intake
SELECT * FROM dbo.v_man_TracksPerDepartment ORDER BY DepartmentName, TrackName; -- Depratments -> Tracks
GO

-- Instructor views
SELECT TOP 30 * FROM dbo.v_Ins_InstructorCourses ORDER BY InstructorID, CourseName; -- Instructors & courses
SELECT TOP 30 * FROM dbo.v_Ins_InstructorExamList ORDER BY ExamID DESC; -- Instructor created-exams with status
SELECT TOP 30 * FROM dbo.v_Ins_QuestionBankByInstructor ORDER BY InstructorID, CourseID, QuestionID; -- Question bank by instructor
SELECT TOP 30 * FROM dbo.View_InstructorCourses ORDER BY InstructorID; -- Instructor courses -> student counts
SELECT TOP 50 * FROM dbo.vw_CourseClasses ORDER BY CourseName, ClassID; -- Course -> class 
SELECT TOP 30 * FROM dbo.v_ins_ExamDetails ORDER BY ExamID DESC; -- Exam details and submission counts
SELECT TOP 50 * FROM dbo.View_ExamQuestions where ExamID = 13 ORDER BY ExamID, QuestionID; -- Exam questions
SELECT TOP 30 * FROM dbo.v_stu_StudentAnswerReview where ExamID = 13; -- All submitted answers from students in Exam_13
SELECT TOP 50 * FROM dbo.View_QuestionsWithModelAnswers WHERE CourseName = 'Power BI Modeling' AND type = 'MCQ' -- Questions from question pool with model answers
GO

-- Student views
SELECT TOP 30 * FROM dbo.v_stu_AvailableExams ORDER BY StudentID, edate; --Exams attached to students and submission status 
SELECT TOP 30 * FROM dbo.v_Stu_StudentExamResults ORDER BY StudentID, CourseName; -- Student exam results
GO


-- SPs (Managing Exam cycle)
-- Instructor views an exam (Any time with Questions and model answers)
EXEC sp_ins_viewExam @InstructorID = 1, @ExamID = 15; 
GO

-- Student views exam (requires active exam date/time for this exam, and the student should be assigned)
EXEC dbo.sp_std_viewExam @StudentID =4, @ExamID = 15; -- Student exam screen
GO

---Student submits answer (requires active exam date/time for this exam, and the student should be assigned)
EXEC sp_SubmitAnswer @StudentID = 4, @ExamID = 15, @QuestionID = 4,  @AnswerText = 'True';
--Grade student exam (for insturctor)
EXEC dbo.sp_FinalExamResult @StudentID = 1, @ExamID = 13; -- Grade submitted Answers from a student for an exam.
GO

--- There are also many Stored procedures for managers/instructors/students to interact with the db
-- Manager SPs:
-- Exec sp_RegisterStudent 'jomana_31','Std@2026','Jomana Ahmed',jomana_31@iti.edu',1,8,1 -- Register new student in a branch/track/intake
-- Exec sp_AddIntake '2026-10-01','2027-06-30',1 -- Add new intake for branch 1
-- Exec sp_AddCourseToTrack 'Intro to Databases','Foundations of DB concepts',100,50 -- Add new course
-- Exec sp_EditBranch 1,'Smart Village Main' -- Edit branch name
-- Exec sp_EditTrack 8,'Data Engineering Advanced' -- Edit track name
-- Exec sp_EditIntake 1,'2025-10-01','2026-07-15' -- Edit intake start/end dates
-- Exec sp_ManageClass NULL,1,1,1,1,2026 -- Add class (ClassID NULL means create)
-- Exec sp_ManageClass 1,1,1,1,1,2026 -- Edit existing class 1
-- Exec sp_ManageCourse 'ADD',NULL,'DB Design',50,100 -- Add course using manager SP
-- Exec sp_ManageCourse 'EDIT',1,'SQL Server Fundamentals - Updated',50,100 -- Edit course 1
-- Exec sp_ManageCourse 'DELETE',99,NULL,NULL,NULL -- Delete course 99 if not assigned to classes
-- Exec sp_SaveInstructor NULL,'Test Instructor','test.inst@iti.gov.eg','inst_test_01','Inst@Test2026' -- Add new instructor
-- Exec sp_SaveInstructor 1,'Ahmed Ali Updated','ahmed.ali.updated@iti.gov.eg',NULL,NULL -- Edit instructor profile only
-- Exec sp_DeleteStudent_Hard 30,0 -- Safety test (0 => should block delete)
-- Exec sp_DeleteClass_Hard 20,0 -- Safety test (0 => should block delete)
-- Exec sp_DeleteIntake_Hard 5,0 -- Safety test (0 => should block delete)
-- Exec sp_DeleteTrack_Hard 9,0 -- Safety test (0 => should block delete)
-- Exec sp_DeleteBranch_Hard 3,0 -- Safety test (0 => should block delete)

-- Instructor SPs:
-- Exec sp_ins_viewExam 1,13 -- Instructor views exam content + model answers
-- Exec sp_CreateRandomExam 1,1,'10:00:00','12:00:00','Normal','Calculator allowed','2026-05-30',2,1,1 -- Create exam and random questions
-- Exec sp_AddQuestion 1,'MCQ','What does SQL stand for?',5,'Structured Query Language','Simple Query Language,Sequential Query Language,System Query Language',NULL,NULL -- Add MCQ question to question pool
-- Exec sp_AddQuestion 1,'TF','A primary key accepts NULL.',5,NULL,NULL,0,NULL -- Add TF question
-- Exec sp_AddQuestion 1,'Text','Explain normalization briefly.',10,NULL,NULL,NULL,'redundancy,integrity,normal forms' -- Add Text question with keywords
-- Exec sp_EditQuestion 1,'Updated question text',5,'Correct option','Wrong1,Wrong2,Wrong3',NULL,NULL -- Edit MCQ question/answers
-- Exec sp_RemoveQuestion 999 -- Remove question from pool (must not be used in any exam)
-- Exec sp_AssignStudentsToExam 13,2,NULL -- Assign student 2 only to exam 13
-- Exec sp_AssignStudentsToExam 13,NULL,2 -- Assign all track 2 students (valid branch/intake) to exam 13
-- Exec sp_RemoveStudentFromExam 13,2,NULL -- Remove one student from exam 13
-- Exec sp_RemoveStudentFromExam 13,NULL,2 -- Remove all track 2 students from exam 13
-- Exec sp_DeleteExam 13 -- Delete upcoming exam 13 (blocked if past/ongoing)
