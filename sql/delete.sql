SET @exam_id = 1;

SELECT * FROM exams WHERE exam_id = @exam_id;
SELECT * FROM exam_questions WHERE exam_id = @exam_id;
SELECT * FROM scores WHERE exam_id = @exam_id;

START TRANSACTION;

DELETE FROM scores WHERE exam_id = @exam_id;
DELETE FROM exam_questions WHERE exam_id = @exam_id;
DELETE FROM exams WHERE exam_id = @exam_id;

COMMIT;

SELECT * FROM exams WHERE exam_id = @exam_id;
SELECT * FROM exam_questions WHERE exam_id = @exam_id;
SELECT * FROM scores WHERE exam_id = @exam_id;
