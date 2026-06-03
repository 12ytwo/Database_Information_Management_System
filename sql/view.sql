DROP VIEW IF EXISTS v_score_info;

CREATE VIEW v_score_info AS
SELECT
    s.score_id,
    s.student_id,
    u.username,
    u.real_name,
    e.exam_id,
    e.exam_name,
    s.total_score,
    s.submit_time
FROM scores s
JOIN users u ON s.student_id = u.user_id
JOIN exams e ON s.exam_id = e.exam_id;
