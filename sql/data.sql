SET NAMES utf8mb4;
SET SQL_SAFE_UPDATES = 0;

DELETE FROM student_answers;
DELETE FROM scores;
DELETE FROM exam_questions;
DELETE FROM exams;
DELETE FROM choice_questions;
DELETE FROM blank_questions;
DELETE FROM questions;
DELETE FROM student;
DELETE FROM teacher;
DELETE FROM users;

ALTER TABLE users AUTO_INCREMENT = 1;
ALTER TABLE questions AUTO_INCREMENT = 1;
ALTER TABLE exams AUTO_INCREMENT = 1;
ALTER TABLE scores AUTO_INCREMENT = 1;

INSERT INTO users (username, password, real_name) VALUES
('admin', '123456', 'Admin User'),
('2412266', '123456', 'Yang Ying');

INSERT INTO teacher (user_id, teacher_no)
SELECT user_id, 'T001'
FROM users
WHERE username = 'admin';

INSERT INTO student (user_id, student_no)
SELECT user_id, '2412266' FROM users WHERE username = '2412266';

SELECT user_id INTO @teacher_id
FROM teacher
LIMIT 1;

INSERT INTO exams (teacher_id, exam_name, description, start_time, end_time, status)
VALUES (@teacher_id, 'quiz1', '', NOW(), DATE_ADD(NOW(), INTERVAL 30 DAY), 'open');
SET @exam1 := LAST_INSERT_ID();

INSERT INTO exams (teacher_id, exam_name, description, start_time, end_time, status)
VALUES (@teacher_id, 'quiz2', '', NOW(), DATE_ADD(NOW(), INTERVAL 30 DAY), 'open');
SET @exam2 := LAST_INSERT_ID();

INSERT INTO exams (teacher_id, exam_name, description, start_time, end_time, status)
VALUES (@teacher_id, 'quiz3', '', NOW(), DATE_ADD(NOW(), INTERVAL 30 DAY), 'open');
SET @exam3 := LAST_INSERT_ID();

INSERT INTO questions (question_text, score) VALUES ('SQL语言具有以下功能', 5);
SET @q1 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q1, 'single', '关系规范化，数据操纵，数据控制', '数据定义，数据操纵，数据控制', '数据定义，关系规范化，数据控制', '数据定义，关系规范化，数据操纵', 0, 1, 0, 0
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam1, @q1);

INSERT INTO questions (question_text, score) VALUES ('使用CREATE TABLE语句建立的是', 5);
SET @q2 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q2, 'single', '数据库', '表', '视图', '索引', 0, 1, 0, 0
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam1, @q2);

INSERT INTO questions (question_text, score) VALUES ('若用如下SQL语句创建一个表student: CREATE TABLE student (NO CHAR(4) NOT NULL, NAME CHAR(8) NOT NULL, SEX CHAR(2), AGE INT) 可以插入到student表中的是', 5);
SET @q3 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q3, 'multiple', '(''1031'', ''曾华'', 男, 23)', '(''1031'', ''曾华'', NULL, NULL)', '(''NULL'', ''曾华'', ''男'', 23)', '(''1031'', NULL, ''男'', 23)', 1, 1, 0, 0
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam1, @q3);

INSERT INTO questions (question_text, score) VALUES ('声明为UNIQUE的属性是否可以出现空值？是否允许多个空值？声明为PRIMARY KEY的属性是否可以出现空值？', 5);
SET @q4 := LAST_INSERT_ID();
INSERT INTO blank_questions (question_id, correct_text) VALUES (@q4, 'UNIQUE可以出现空值且允许多个空值；PRIMARY KEY不可以出现空值');
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam1, @q4);

INSERT INTO questions (question_text, score) VALUES ('假设有如下SQL语句 create table students(name varchar(20) unique, sno varchar(20) unique); 则说明', 5);
SET @q5 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q5, 'multiple', '属性name中不允许出现重复值', '属性sno中不允许出现重复值', '属性name和sno中不允许出现重复的值组', '这是错误的写法', 1, 1, 0, 0
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam2, @q5);

INSERT INTO questions (question_text, score) VALUES ('假设有如下SQL语句 create table students(name varchar(20) primary key, sno varchar(20) primary key); 则说明', 5);
SET @q6 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q6, 'single', '属性name为主键', '属性sno为主键', '属性name和sno共同构成主键', '这是错误的写法', 0, 0, 0, 1
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam2, @q6);

INSERT INTO questions (question_text, score) VALUES ('对于一个表来说，unique和primary key的区别是', 5);
SET @q7 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q7, 'multiple', '没有区别', 'unique可以出现空值，primary key不可以出现空值', 'unique可以有多个，primary key只可以有一个', 'unique可以出现多个空值，primary key只可以出现一个空值', 0, 1, 1, 0
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam2, @q7);

INSERT INTO questions (question_text, score) VALUES ('假设有如下SQL语句 create table students(name varchar(20), sno varchar(20), unique(name,sno)); 则说明', 5);
SET @q8 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q8, 'single', '属性name中不允许出现重复值', '属性name和sno中不允许出现重复的值组', '属性sno中不允许出现重复值', '这是错误的写法', 0, 1, 0, 0
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam2, @q8);

INSERT INTO questions (question_text, score) VALUES ('已知关系模式 R(a,b) 和 S(b,c): Q1: SELECT a FROM R,S WHERE R.b=S.b; Q2: SELECT a FROM R WHERE b IN (SELECT b FROM S); 则', 5);
SET @q9 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q9, 'single', 'Q1和Q2产生的结果一样', 'Q1的结果总是包含Q2的结果', 'Q2的结果总是包含Q1的结果', 'Q1和Q2产生不同的结果', 1, 0, 0, 0
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam2, @q9);

INSERT INTO questions (question_text, score) VALUES ('Q1: SELECT α FROM R WHERE b>= ANY (SELECT d FROM S WHERE c>10); Q2: SELECT α FROM R WHERE b>= ALL (SELECT d FROM S WHERE c>10); 则', 5);
SET @q10 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q10, 'single', 'Q1和Q2产生的结果一样', 'Q1的结果总是包含Q2的结果', 'Q2的结果总是包含Q1的结果', 'Q1和Q2产生不同的结果', 0, 1, 0, 0
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam2, @q10);

INSERT INTO questions (question_text, score) VALUES ('在下列查询中，R是任意的关系模式：Q1: (SELECT * FROM R) UNION (SELECT * FROM R); Q2: SELECT * FROM R; 则', 5);
SET @q11 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q11, 'single', 'Q1和Q2产生的结果一样', 'Q1的结果总是包含Q2的结果', 'Q2的结果总是包含Q1的结果', 'Q1和Q2产生不同的结果', 1, 0, 0, 0
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam2, @q11);

INSERT INTO questions (question_text, score) VALUES ('Q1: SELECT DISTINCT * FROM R; Q2: (SELECT * FROM R) INTERSECT (SELECT * FROM R); 则', 5);
SET @q12 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q12, 'single', 'Q1和Q2产生的结果一样', 'Q1的结果总是包含Q2的结果', 'Q2的结果总是包含Q1的结果', 'Q1和Q2产生不同的结果', 1, 0, 0, 0
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam2, @q12);

INSERT INTO questions (question_text, score) VALUES ('向关系Department(deptno,deptname,location)插入信息：宣传部d4在上海，正确的SQL语句是', 5);
SET @q13 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q13, 'multiple', 'INSERT INTO Department Values(''d4'',''宣传部'',''上海'');', 'INSERT INTO Department(deptno,deptname,location) Values(''d4'',''宣传部'',''上海'');', 'INSERT INTO Department(location,deptname,deptno) Values(''上海'',''宣传部'',''d4'');', 'INSERT INTO Department Values(''上海'',''宣传部'',''d4'');', 1, 1, 1, 0
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam3, @q13);

INSERT INTO questions (question_text, score) VALUES ('SQL中的权限包括', 5);
SET @q14 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q14, 'multiple', 'SELECT FROM', 'UPDATE', 'DELETE FROM', 'INSERT INTO', 1, 1, 1, 1
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam3, @q14);

INSERT INTO questions (question_text, score) VALUES ('在SQL语言中，使用权的授予使用命令', 5);
SET @q15 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q15, 'multiple', 'GRANT', 'REVOKE', 'GIVE', 'N/A', 1, 1, 0, 0
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam3, @q15);

INSERT INTO questions (question_text, score) VALUES ('Initially, user A is the owner of relation R, and no other user holds privileges on R. The following are executed: by A: GRANT UPDATE ON R TO B; by A: GRANT UPDATE(a) ON R TO C WITH GRANT OPTION; by C: GRANT UPDATE(a) ON R TO B WITH GRANT OPTION; by A: REVOKE UPDATE(a) ON R FROM C CASCADE. Which statement is true?', 5);
SET @q16 := LAST_INSERT_ID();
INSERT INTO choice_questions (
    question_id, choice_type, option_a, option_b, option_c, option_d,
    correct_a, correct_b, correct_c, correct_d
) VALUES (
    @q16, 'single', 'B can update any attribute of R except a but cannot grant that privilege.', 'B has no privileges on R and cannot grant any.', 'B can update any attribute of R except a, but can grant others the privilege to update R:a.', 'B can perform any update on R but cannot grant that privilege.', 1, 0, 0, 0
);
INSERT INTO exam_questions (exam_id, question_id) VALUES (@exam3, @q16);

SET SQL_SAFE_UPDATES = 1;
