DROP TRIGGER IF EXISTS trg_questions_before_insert;
DROP TRIGGER IF EXISTS trg_questions_before_update;
DROP TRIGGER IF EXISTS trg_choice_questions_before_insert;
DROP TRIGGER IF EXISTS trg_choice_questions_before_update;
DROP TRIGGER IF EXISTS trg_blank_questions_before_insert;
DROP TRIGGER IF EXISTS trg_blank_questions_before_update;
DROP TRIGGER IF EXISTS trg_student_answers_before_insert;
DROP TRIGGER IF EXISTS trg_student_answers_before_update;

DELIMITER $$

CREATE TRIGGER trg_questions_before_insert
BEFORE INSERT ON questions
FOR EACH ROW
BEGIN
    IF TRIM(NEW.question_text) = '' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'question_text cannot be empty';
    END IF;

    IF NEW.score <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'score must be greater than 0';
    END IF;
END$$

CREATE TRIGGER trg_questions_before_update
BEFORE UPDATE ON questions
FOR EACH ROW
BEGIN
    IF TRIM(NEW.question_text) = '' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'question_text cannot be empty';
    END IF;

    IF NEW.score <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'score must be greater than 0';
    END IF;
END$$

CREATE TRIGGER trg_choice_questions_before_insert
BEFORE INSERT ON choice_questions
FOR EACH ROW
BEGIN
    DECLARE v_correct_count INT;

    IF NEW.choice_type NOT IN ('single', 'multiple') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'choice_type must be single/multiple';
    END IF;

    IF TRIM(NEW.option_a) = '' OR TRIM(NEW.option_b) = '' OR TRIM(NEW.option_c) = '' OR TRIM(NEW.option_d) = '' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'all four options must be provided';
    END IF;

    IF EXISTS (SELECT 1 FROM blank_questions WHERE question_id = NEW.question_id) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'question already exists as blank question';
    END IF;

    SET v_correct_count = IFNULL(NEW.correct_a, 0) + IFNULL(NEW.correct_b, 0) + IFNULL(NEW.correct_c, 0) + IFNULL(NEW.correct_d, 0);

    IF NEW.choice_type = 'single' AND v_correct_count <> 1 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'single question must have exactly one correct option';
    END IF;

    IF NEW.choice_type = 'multiple' AND v_correct_count < 2 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'multiple question must have at least two correct options';
    END IF;
END$$

CREATE TRIGGER trg_choice_questions_before_update
BEFORE UPDATE ON choice_questions
FOR EACH ROW
BEGIN
    DECLARE v_correct_count INT;

    IF NEW.choice_type NOT IN ('single', 'multiple') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'choice_type must be single/multiple';
    END IF;

    IF TRIM(NEW.option_a) = '' OR TRIM(NEW.option_b) = '' OR TRIM(NEW.option_c) = '' OR TRIM(NEW.option_d) = '' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'all four options must be provided';
    END IF;

    SET v_correct_count = IFNULL(NEW.correct_a, 0) + IFNULL(NEW.correct_b, 0) + IFNULL(NEW.correct_c, 0) + IFNULL(NEW.correct_d, 0);

    IF NEW.choice_type = 'single' AND v_correct_count <> 1 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'single question must have exactly one correct option';
    END IF;

    IF NEW.choice_type = 'multiple' AND v_correct_count < 2 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'multiple question must have at least two correct options';
    END IF;
END$$

CREATE TRIGGER trg_blank_questions_before_insert
BEFORE INSERT ON blank_questions
FOR EACH ROW
BEGIN
    IF TRIM(NEW.correct_text) = '' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'correct_text cannot be empty';
    END IF;

    IF EXISTS (SELECT 1 FROM choice_questions WHERE question_id = NEW.question_id) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'question already exists as choice question';
    END IF;
END$$

CREATE TRIGGER trg_blank_questions_before_update
BEFORE UPDATE ON blank_questions
FOR EACH ROW
BEGIN
    IF TRIM(NEW.correct_text) = '' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'correct_text cannot be empty';
    END IF;
END$$

CREATE TRIGGER trg_student_answers_before_insert
BEFORE INSERT ON student_answers
FOR EACH ROW
BEGIN
    DECLARE v_exam_id INT;
    DECLARE v_choice_type VARCHAR(20);
    DECLARE v_is_choice INT DEFAULT 0;
    DECLARE v_is_blank INT DEFAULT 0;
    DECLARE v_selected_count INT DEFAULT 0;

    SELECT exam_id INTO v_exam_id
    FROM scores
    WHERE score_id = NEW.score_id;

    IF v_exam_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'score record not found';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM exam_questions
        WHERE exam_id = v_exam_id AND question_id = NEW.question_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'question does not belong to this exam';
    END IF;

    SELECT COUNT(*) INTO v_is_choice
    FROM choice_questions
    WHERE question_id = NEW.question_id;

    SELECT COUNT(*) INTO v_is_blank
    FROM blank_questions
    WHERE question_id = NEW.question_id;

    SET v_selected_count = IFNULL(NEW.selected_a, 0) + IFNULL(NEW.selected_b, 0) + IFNULL(NEW.selected_c, 0) + IFNULL(NEW.selected_d, 0);

    IF v_is_choice = 1 THEN
        SELECT choice_type INTO v_choice_type
        FROM choice_questions
        WHERE question_id = NEW.question_id;

        IF NEW.blank_text IS NOT NULL AND TRIM(NEW.blank_text) = '' THEN
            SET NEW.blank_text = NULL;
        END IF;

        IF NEW.blank_text IS NOT NULL AND TRIM(NEW.blank_text) <> '' THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'choice question cannot have blank_text';
        END IF;

        IF v_choice_type = 'single' AND v_selected_count > 1 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'single question can select at most one option';
        END IF;
    ELSEIF v_is_blank = 1 THEN
        IF v_selected_count <> 0 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'blank question cannot select choice options';
        END IF;

        IF NEW.blank_text IS NOT NULL AND TRIM(NEW.blank_text) = '' THEN
            SET NEW.blank_text = NULL;
        END IF;
    ELSE
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'question subtype not found';
    END IF;
END$$

CREATE TRIGGER trg_student_answers_before_update
BEFORE UPDATE ON student_answers
FOR EACH ROW
BEGIN
    DECLARE v_exam_id INT;
    DECLARE v_choice_type VARCHAR(20);
    DECLARE v_is_choice INT DEFAULT 0;
    DECLARE v_is_blank INT DEFAULT 0;
    DECLARE v_selected_count INT DEFAULT 0;

    SELECT exam_id INTO v_exam_id
    FROM scores
    WHERE score_id = NEW.score_id;

    IF v_exam_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'score record not found';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM exam_questions
        WHERE exam_id = v_exam_id AND question_id = NEW.question_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'question does not belong to this exam';
    END IF;

    SELECT COUNT(*) INTO v_is_choice
    FROM choice_questions
    WHERE question_id = NEW.question_id;

    SELECT COUNT(*) INTO v_is_blank
    FROM blank_questions
    WHERE question_id = NEW.question_id;

    SET v_selected_count = IFNULL(NEW.selected_a, 0) + IFNULL(NEW.selected_b, 0) + IFNULL(NEW.selected_c, 0) + IFNULL(NEW.selected_d, 0);

    IF v_is_choice = 1 THEN
        SELECT choice_type INTO v_choice_type
        FROM choice_questions
        WHERE question_id = NEW.question_id;

        IF NEW.blank_text IS NOT NULL AND TRIM(NEW.blank_text) = '' THEN
            SET NEW.blank_text = NULL;
        END IF;

        IF NEW.blank_text IS NOT NULL AND TRIM(NEW.blank_text) <> '' THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'choice question cannot have blank_text';
        END IF;

        IF v_choice_type = 'single' AND v_selected_count > 1 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'single question can select at most one option';
        END IF;
    ELSEIF v_is_blank = 1 THEN
        IF v_selected_count <> 0 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'blank question cannot select choice options';
        END IF;

        IF NEW.blank_text IS NOT NULL AND TRIM(NEW.blank_text) = '' THEN
            SET NEW.blank_text = NULL;
        END IF;
    ELSE
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'question subtype not found';
    END IF;
END$$

DELIMITER ;
