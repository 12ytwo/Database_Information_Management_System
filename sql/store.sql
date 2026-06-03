DROP PROCEDURE IF EXISTS submit_exam_score;

DELIMITER $$

CREATE PROCEDURE submit_exam_score(
    IN p_score_id INT
)
BEGIN
    DECLARE v_score_count INT DEFAULT 0;
    DECLARE v_total_score INT DEFAULT 0;
    DECLARE v_submit_time DATETIME DEFAULT NULL;

    SELECT COUNT(*), MAX(submit_time) INTO v_score_count, v_submit_time
    FROM scores
    WHERE score_id = p_score_id;

    IF v_score_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'score record not found';
    END IF;

    IF v_submit_time IS NOT NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'This exam has already been submitted';
    ELSE
        UPDATE student_answers sa
        LEFT JOIN choice_questions cq ON sa.question_id = cq.question_id
        LEFT JOIN blank_questions bq ON sa.question_id = bq.question_id
        SET sa.is_correct = CASE
            WHEN cq.question_id IS NOT NULL THEN
                CASE
                    WHEN IFNULL(sa.selected_a, 0) = IFNULL(cq.correct_a, 0)
                     AND IFNULL(sa.selected_b, 0) = IFNULL(cq.correct_b, 0)
                     AND IFNULL(sa.selected_c, 0) = IFNULL(cq.correct_c, 0)
                     AND IFNULL(sa.selected_d, 0) = IFNULL(cq.correct_d, 0)
                    THEN 1
                    ELSE 0
                END
            WHEN bq.question_id IS NOT NULL THEN
                CASE
                    WHEN LOWER(TRIM(IFNULL(sa.blank_text, ''))) = LOWER(TRIM(bq.correct_text))
                    THEN 1
                    ELSE 0
                END
            ELSE 0
        END
        WHERE sa.score_id = p_score_id;

        SELECT IFNULL(SUM(q.score), 0) INTO v_total_score
        FROM student_answers sa
        JOIN questions q ON sa.question_id = q.question_id
        WHERE sa.score_id = p_score_id
          AND sa.is_correct = 1;

        UPDATE scores
        SET total_score = v_total_score,
            submit_time = NOW()
        WHERE score_id = p_score_id;
    END IF;
END$$

DELIMITER ;
