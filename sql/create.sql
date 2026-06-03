CREATE TABLE users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(100) NOT NULL,
    real_name VARCHAR(50)
);

CREATE TABLE student (
    user_id INT PRIMARY KEY,
    student_no VARCHAR(50) NOT NULL UNIQUE,
    CONSTRAINT fk_student_user FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE CASCADE
);

CREATE TABLE teacher (
    user_id INT PRIMARY KEY,
    teacher_no VARCHAR(50) NOT NULL UNIQUE,
    CONSTRAINT fk_teacher_user FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE CASCADE
);

CREATE TABLE questions (
    question_id INT AUTO_INCREMENT PRIMARY KEY,
    question_text TEXT NOT NULL,
    score INT NOT NULL
);

CREATE TABLE choice_questions (
    question_id INT PRIMARY KEY,
    choice_type VARCHAR(20) NOT NULL,
    option_a VARCHAR(255) NOT NULL,
    option_b VARCHAR(255) NOT NULL,
    option_c VARCHAR(255) NOT NULL,
    option_d VARCHAR(255) NOT NULL,
    correct_a BOOLEAN NOT NULL DEFAULT 0,
    correct_b BOOLEAN NOT NULL DEFAULT 0,
    correct_c BOOLEAN NOT NULL DEFAULT 0,
    correct_d BOOLEAN NOT NULL DEFAULT 0,
    CONSTRAINT fk_cq_question FOREIGN KEY (question_id)
        REFERENCES questions(question_id)
        ON DELETE CASCADE
);

CREATE TABLE blank_questions (
    question_id INT PRIMARY KEY,
    correct_text VARCHAR(255) NOT NULL,
    CONSTRAINT fk_bq_question FOREIGN KEY (question_id)
        REFERENCES questions(question_id)
        ON DELETE CASCADE
);

CREATE TABLE exams (
    exam_id INT AUTO_INCREMENT PRIMARY KEY,
    teacher_id INT NOT NULL,
    exam_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    start_time DATETIME,
    end_time DATETIME,
    status VARCHAR(20),
    CONSTRAINT fk_exam_teacher FOREIGN KEY (teacher_id)
        REFERENCES teacher(user_id)
);

CREATE TABLE exam_questions (
    exam_id INT NOT NULL,
    question_id INT NOT NULL,
    PRIMARY KEY (exam_id, question_id),
    CONSTRAINT fk_eq_exam FOREIGN KEY (exam_id)
        REFERENCES exams(exam_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_eq_question FOREIGN KEY (question_id)
        REFERENCES questions(question_id)
        ON DELETE CASCADE
);

CREATE TABLE scores (
    score_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    exam_id INT NOT NULL,
    total_score INT,
    submit_time DATETIME,
    CONSTRAINT fk_scores_student FOREIGN KEY (student_id)
        REFERENCES student(user_id),
    CONSTRAINT fk_scores_exam FOREIGN KEY (exam_id)
        REFERENCES exams(exam_id)
        ON DELETE CASCADE,
    CONSTRAINT uk_scores_student_exam UNIQUE (student_id, exam_id)
);

CREATE TABLE student_answers (
    answer_id INT AUTO_INCREMENT PRIMARY KEY,
    score_id INT NOT NULL,
    question_id INT NOT NULL,
    selected_a BOOLEAN NOT NULL DEFAULT 0,
    selected_b BOOLEAN NOT NULL DEFAULT 0,
    selected_c BOOLEAN NOT NULL DEFAULT 0,
    selected_d BOOLEAN NOT NULL DEFAULT 0,
    blank_text VARCHAR(255),
    is_correct BOOLEAN,
    CONSTRAINT fk_sa_score FOREIGN KEY (score_id)
        REFERENCES scores(score_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_sa_question FOREIGN KEY (question_id)
        REFERENCES questions(question_id),
    CONSTRAINT uk_sa_score_question UNIQUE (score_id, question_id)
);
