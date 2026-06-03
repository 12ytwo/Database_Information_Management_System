import os
from functools import wraps

import pymysql
from dotenv import load_dotenv
from flask import Flask, flash, redirect, render_template, request, session, url_for

from db import get_connection

load_dotenv(dotenv_path=os.path.join(os.path.dirname(__file__), ".env"), override=True)
app = Flask(__name__)
app.secret_key = os.getenv("SECRET_KEY", "dev-secret-key")

CHOICE_LETTERS = ("A", "B", "C", "D")

QUESTION_TYPE_CASE = """
CASE
    WHEN cq.question_id IS NOT NULL THEN cq.choice_type
    WHEN bq.question_id IS NOT NULL THEN 'blank'
    ELSE 'unknown'
END
"""

CORRECT_ANSWER_EXPR = """
CONCAT_WS(',',
    IF(cq.correct_a, 'A', NULL),
    IF(cq.correct_b, 'B', NULL),
    IF(cq.correct_c, 'C', NULL),
    IF(cq.correct_d, 'D', NULL)
)
"""


def normalize_answer_letters(raw_value):
    if not raw_value:
        return []
    if isinstance(raw_value, list):
        tokens = raw_value
    else:
        normalized = raw_value.replace("\uff0c", ",").replace(" ", "")
        tokens = normalized.split(",")
    cleaned = []
    for token in tokens:
        t = token.strip().upper()
        if t in CHOICE_LETTERS and t not in cleaned:
            cleaned.append(t)
    return cleaned


def build_choice_flags(raw_value):
    selected = set(normalize_answer_letters(raw_value))
    return tuple(1 if letter in selected else 0 for letter in CHOICE_LETTERS)


def resolve_user_role(cur, user_id, username):
    cur.execute("SELECT 1 FROM teacher WHERE user_id=%s LIMIT 1", (user_id,))
    if cur.fetchone():
        return "admin"
    cur.execute("SELECT 1 FROM student WHERE user_id=%s LIMIT 1", (user_id,))
    if cur.fetchone():
        return "student"
    if username == "admin":
        return "admin"
    return None


def login_required(role=None):
    def decorator(func):
        @wraps(func)
        def wrapper(*args, **kwargs):
            if "user_id" not in session:
                flash("Please login first.", "warning")
                return redirect(url_for("login"))
            if role and session.get("role") != role:
                flash("Permission denied.", "danger")
                return redirect(url_for("index"))
            return func(*args, **kwargs)

        return wrapper

    return decorator


@app.route("/")
def index():
    if "user_id" not in session:
        return redirect(url_for("login"))
    if session.get("role") == "admin":
        return redirect(url_for("admin_dashboard"))
    return redirect(url_for("student_dashboard"))


@app.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        username = request.form.get("username", "").strip()
        password = request.form.get("password", "").strip()

        conn = get_connection()
        try:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    SELECT user_id, username, real_name
                    FROM users
                    WHERE username = %s AND password = %s
                    """,
                    (username, password),
                )
                user = cur.fetchone()
            if user:
                with conn.cursor() as cur:
                    resolved_role = resolve_user_role(cur, user["user_id"], user["username"])
                if not resolved_role:
                    flash("Account exists but has no subtype role mapping.", "danger")
                    return render_template("login.html")
                session["user_id"] = user["user_id"]
                session["username"] = user["username"]
                session["real_name"] = user.get("real_name") or user["username"]
                session["role"] = resolved_role
                flash("Login successful.", "success")
                return redirect(url_for("index"))
            flash("Invalid username or password.", "danger")
        finally:
            conn.close()

    return render_template("login.html")


@app.route("/logout")
def logout():
    session.clear()
    flash("You have logged out.", "info")
    return redirect(url_for("login"))


@app.route("/admin")
@login_required(role="admin")
def admin_dashboard():
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT COUNT(*) AS c FROM student")
            student_count = cur.fetchone()["c"]
            cur.execute("SELECT COUNT(*) AS c FROM questions")
            question_count = cur.fetchone()["c"]
            cur.execute("SELECT COUNT(*) AS c FROM exams")
            exam_count = cur.fetchone()["c"]
            cur.execute("SELECT COUNT(*) AS c FROM scores")
            score_count = cur.fetchone()["c"]
    finally:
        conn.close()

    return render_template(
        "admin_dashboard.html",
        student_count=student_count,
        question_count=question_count,
        exam_count=exam_count,
        score_count=score_count,
    )


@app.route("/student")
@login_required(role="student")
def student_dashboard():
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT e.exam_id, e.exam_name, e.description, e.status,
                       CASE WHEN s.score_id IS NULL THEN 0 ELSE 1 END AS submitted
                FROM exams e
                LEFT JOIN scores s
                  ON s.exam_id = e.exam_id AND s.student_id = %s
                ORDER BY e.exam_id DESC
                """,
                (session["user_id"],),
            )
            exams = cur.fetchall()
    finally:
        conn.close()

    return render_template("student_dashboard.html", exams=exams)


@app.route("/questions", methods=["GET", "POST"])
@login_required(role="admin")
def question_management():
    conn = get_connection()
    try:
        if request.method == "POST":
            question_type = request.form.get("question_type", "single").strip().lower()
            question_text = request.form.get("question_text", "").strip()
            option_a = request.form.get("option_a", "").strip()
            option_b = request.form.get("option_b", "").strip()
            option_c = request.form.get("option_c", "").strip()
            option_d = request.form.get("option_d", "").strip()
            correct_answer = request.form.get("correct_answer", "").strip()
            blank_answer = request.form.get("blank_answer", "").strip()
            score = request.form.get("score", "0").strip()

            try:
                with conn.cursor() as cur:
                    cur.execute(
                        """
                        INSERT INTO questions (question_text, score)
                        VALUES (%s, %s)
                        """,
                        (question_text, score),
                    )
                    question_id = cur.lastrowid

                    if question_type == "blank":
                        cur.execute(
                            """
                            INSERT INTO blank_questions (question_id, correct_text)
                            VALUES (%s, %s)
                            """,
                            (question_id, blank_answer),
                        )
                    else:
                        correct_a, correct_b, correct_c, correct_d = build_choice_flags(correct_answer)
                        cur.execute(
                            """
                            INSERT INTO choice_questions (
                                question_id, choice_type,
                                option_a, option_b, option_c, option_d,
                                correct_a, correct_b, correct_c, correct_d
                            )
                            VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
                            """,
                            (
                                question_id,
                                question_type,
                                option_a,
                                option_b,
                                option_c,
                                option_d,
                                correct_a,
                                correct_b,
                                correct_c,
                                correct_d,
                            ),
                        )
                conn.commit()
                flash("Question created.", "success")
                return redirect(url_for("question_management"))
            except pymysql.MySQLError as e:
                conn.rollback()
                msg = str(e)
                if hasattr(e, "args") and len(e.args) > 1:
                    msg = e.args[1]
                flash(f"Create failed: {msg}", "danger")

        with conn.cursor() as cur:
            cur.execute(
                f"""
                SELECT
                    q.question_id,
                    {QUESTION_TYPE_CASE} AS question_type,
                    q.question_text,
                    q.score,
                    cq.option_a,
                    cq.option_b,
                    cq.option_c,
                    cq.option_d,
                    {CORRECT_ANSWER_EXPR} AS correct_answer,
                    bq.correct_text AS blank_answer
                FROM questions q
                LEFT JOIN choice_questions cq ON q.question_id = cq.question_id
                LEFT JOIN blank_questions bq ON q.question_id = bq.question_id
                ORDER BY q.question_id DESC
                """
            )
            questions = cur.fetchall()
    finally:
        conn.close()

    return render_template("questions.html", questions=questions)


@app.route("/questions/<int:question_id>/delete", methods=["POST"])
@login_required(role="admin")
def delete_question(question_id):
    conn = get_connection()
    try:
        conn.begin()
        with conn.cursor() as cur:
            cur.execute(
                f"""
                SELECT
                    q.question_id,
                    q.question_text,
                    {QUESTION_TYPE_CASE} AS question_type,
                    COUNT(DISTINCT eq.exam_id) AS linked_exam_count,
                    COUNT(DISTINCT sa.answer_id) AS answer_count,
                    COUNT(DISTINCT sa.score_id) AS affected_score_count
                FROM questions q
                LEFT JOIN choice_questions cq ON q.question_id = cq.question_id
                LEFT JOIN blank_questions bq ON q.question_id = bq.question_id
                LEFT JOIN exam_questions eq ON q.question_id = eq.question_id
                LEFT JOIN student_answers sa ON q.question_id = sa.question_id
                WHERE q.question_id = %s
                GROUP BY q.question_id, q.question_text, {QUESTION_TYPE_CASE}
                """,
                (question_id,),
            )
            question_info = cur.fetchone()

            if not question_info:
                conn.rollback()
                flash("Question not found.", "warning")
                return redirect(url_for("question_management"))

            cur.execute(
                "SELECT DISTINCT score_id FROM student_answers WHERE question_id = %s",
                (question_id,),
            )
            affected_score_ids = [row["score_id"] for row in cur.fetchall()]

            cur.execute("DELETE FROM student_answers WHERE question_id = %s", (question_id,))
            deleted_answers = cur.rowcount

            cur.execute("DELETE FROM exam_questions WHERE question_id = %s", (question_id,))
            deleted_exam_links = cur.rowcount

            cur.execute("DELETE FROM choice_questions WHERE question_id = %s", (question_id,))
            deleted_choice_rows = cur.rowcount

            cur.execute("DELETE FROM blank_questions WHERE question_id = %s", (question_id,))
            deleted_blank_rows = cur.rowcount

            cur.execute("DELETE FROM questions WHERE question_id = %s", (question_id,))
            deleted_question_rows = cur.rowcount

            for score_id in affected_score_ids:
                cur.execute(
                    """
                    SELECT IFNULL(SUM(q.score), 0) AS total_score
                    FROM student_answers sa
                    JOIN questions q ON sa.question_id = q.question_id
                    WHERE sa.score_id = %s
                      AND sa.is_correct = 1
                    """,
                    (score_id,),
                )
                recalculated_total = cur.fetchone()["total_score"]
                cur.execute(
                    "UPDATE scores SET total_score = %s WHERE score_id = %s",
                    (recalculated_total, score_id),
                )

        conn.commit()
        flash(
            (
                f"Question delete succeeded: #{question_info['question_id']} "
                f"({question_info['question_type']}, exams linked: {question_info['linked_exam_count']}, "
                f"answers deleted: {deleted_answers}, exam links deleted: {deleted_exam_links}, "
                f"choice rows deleted: {deleted_choice_rows}, blank rows deleted: {deleted_blank_rows}, "
                f"question rows deleted: {deleted_question_rows}, scores recalculated: {len(affected_score_ids)})."
            ),
            "success",
        )
    except pymysql.MySQLError as e:
        conn.rollback()
        msg = str(e)
        if hasattr(e, "args") and len(e.args) > 1:
            msg = e.args[1]
        flash(f"Question delete failed: {msg}", "danger")
    finally:
        conn.close()

    return redirect(url_for("question_management"))


@app.route("/exams", methods=["GET", "POST"])
@login_required()
def exam_list():
    conn = get_connection()
    try:
        if request.method == "POST" and session.get("role") == "admin":
            exam_name = request.form.get("exam_name", "").strip()
            description = request.form.get("description", "").strip()
            status = request.form.get("status", "open").strip()
            question_ids = request.form.getlist("question_ids")

            if not exam_name or not question_ids:
                flash("Exam name and at least one question are required.", "warning")
                return redirect(url_for("exam_list"))

            try:
                with conn.cursor() as cur:
                    cur.execute("SELECT exam_id FROM exams WHERE exam_name=%s LIMIT 1", (exam_name,))
                    if cur.fetchone():
                        flash("Exam name already exists, please use another name.", "warning")
                        return redirect(url_for("exam_list"))
                    cur.execute(
                        """
                        INSERT INTO exams (teacher_id, exam_name, description, status)
                        VALUES (%s, %s, %s, %s)
                        """,
                        (session["user_id"], exam_name, description, status),
                    )
                    exam_id = cur.lastrowid
                    for qid in question_ids:
                        cur.execute(
                            "INSERT INTO exam_questions (exam_id, question_id) VALUES (%s, %s)",
                            (exam_id, qid),
                        )
                conn.commit()
                flash("Exam created.", "success")
                return redirect(url_for("exam_list"))
            except pymysql.MySQLError as e:
                conn.rollback()
                msg = str(e)
                if hasattr(e, "args") and len(e.args) > 1:
                    msg = e.args[1]
                flash(f"Create exam failed: {msg}", "danger")

        with conn.cursor() as cur:
            if session.get("role") == "admin":
                cur.execute(
                    """
                    SELECT e.exam_id, e.exam_name, e.description, e.status,
                           COUNT(eq.question_id) AS question_count
                    FROM exams e
                    LEFT JOIN exam_questions eq ON e.exam_id = eq.exam_id
                    GROUP BY e.exam_id, e.exam_name, e.description, e.status
                    ORDER BY e.exam_id DESC
                    """
                )
                exams = cur.fetchall()
                cur.execute(
                    f"""
                    SELECT
                        q.question_id,
                        {QUESTION_TYPE_CASE} AS question_type,
                        q.question_text,
                        q.score
                    FROM questions q
                    LEFT JOIN choice_questions cq ON q.question_id = cq.question_id
                    LEFT JOIN blank_questions bq ON q.question_id = bq.question_id
                    ORDER BY q.question_id DESC
                    """
                )
                questions = cur.fetchall()
            else:
                cur.execute(
                    """
                    SELECT e.exam_id, e.exam_name, e.description, e.status,
                           CASE WHEN s.score_id IS NULL THEN 0 ELSE 1 END AS submitted
                    FROM exams e
                    LEFT JOIN scores s
                      ON s.exam_id = e.exam_id AND s.student_id = %s
                    ORDER BY e.exam_id DESC
                    """,
                    (session["user_id"],),
                )
                exams = cur.fetchall()
                questions = []
    finally:
        conn.close()

    return render_template("exams.html", exams=exams, questions=questions)


@app.route("/exams/<int:exam_id>/delete", methods=["POST"])
@login_required(role="admin")
def delete_exam(exam_id):
    conn = get_connection()
    try:
        conn.begin()
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT
                    e.exam_name,
                    COUNT(DISTINCT eq.question_id) AS question_count,
                    COUNT(DISTINCT s.score_id) AS score_count
                FROM exams e
                LEFT JOIN exam_questions eq ON e.exam_id = eq.exam_id
                LEFT JOIN scores s ON e.exam_id = s.exam_id
                WHERE e.exam_id = %s
                GROUP BY e.exam_id, e.exam_name
                """,
                (exam_id,),
            )
            exam_info = cur.fetchone()

            if not exam_info:
                conn.rollback()
                flash("Exam not found.", "warning")
                return redirect(url_for("exam_list"))

            cur.execute("DELETE FROM scores WHERE exam_id = %s", (exam_id,))
            deleted_scores = cur.rowcount

            cur.execute("DELETE FROM exam_questions WHERE exam_id = %s", (exam_id,))
            deleted_exam_questions = cur.rowcount

            cur.execute("DELETE FROM exams WHERE exam_id = %s", (exam_id,))
            deleted_exams = cur.rowcount

        conn.commit()
        flash(
            (
                f"Transaction delete succeeded: {exam_info['exam_name']} "
                f"(questions linked: {exam_info['question_count']}, "
                f"score records deleted: {deleted_scores}, "
                f"exam-question records deleted: {deleted_exam_questions}, "
                f"exam records deleted: {deleted_exams})."
            ),
            "success",
        )
    except pymysql.MySQLError as e:
        conn.rollback()
        msg = str(e)
        if hasattr(e, "args") and len(e.args) > 1:
            msg = e.args[1]
        flash(f"Transaction delete failed: {msg}", "danger")
    finally:
        conn.close()

    return redirect(url_for("exam_list"))


@app.route("/exam/<int:exam_id>")
@login_required(role="student")
def take_exam(exam_id):
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT exam_id, exam_name, description FROM exams WHERE exam_id=%s", (exam_id,))
            exam = cur.fetchone()
            if not exam:
                flash("Exam not found.", "danger")
                return redirect(url_for("exam_list"))

            cur.execute(
                f"""
                SELECT
                    q.question_id,
                    {QUESTION_TYPE_CASE} AS question_type,
                    q.question_text,
                    q.score,
                    cq.option_a,
                    cq.option_b,
                    cq.option_c,
                    cq.option_d
                FROM exam_questions eq
                JOIN questions q ON eq.question_id = q.question_id
                LEFT JOIN choice_questions cq ON q.question_id = cq.question_id
                LEFT JOIN blank_questions bq ON q.question_id = bq.question_id
                WHERE eq.exam_id = %s
                ORDER BY q.question_id
                """,
                (exam_id,),
            )
            questions = cur.fetchall()

            cur.execute(
                "SELECT score_id FROM scores WHERE student_id=%s AND exam_id=%s",
                (session["user_id"], exam_id),
            )
            already_submitted = cur.fetchone() is not None
    finally:
        conn.close()

    return render_template(
        "take_exam.html",
        exam=exam,
        questions=questions,
        already_submitted=already_submitted,
    )


@app.route("/exam/<int:exam_id>/submit", methods=["POST"])
@login_required(role="student")
def submit_exam(exam_id):
    student_id = session["user_id"]
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT score_id FROM scores WHERE student_id=%s AND exam_id=%s", (student_id, exam_id))
            if cur.fetchone():
                flash("You already submitted this exam.", "warning")
                return redirect(url_for("score_list"))

            cur.execute(
                """
                INSERT INTO scores (student_id, exam_id, total_score, submit_time)
                VALUES (%s, %s, 0, NULL)
                """,
                (student_id, exam_id),
            )
            score_id = cur.lastrowid

            cur.execute(
                f"""
                SELECT
                    q.question_id,
                    {QUESTION_TYPE_CASE} AS question_type
                FROM exam_questions eq
                JOIN questions q ON eq.question_id = q.question_id
                LEFT JOIN choice_questions cq ON q.question_id = cq.question_id
                LEFT JOIN blank_questions bq ON q.question_id = bq.question_id
                WHERE eq.exam_id=%s
                ORDER BY q.question_id
                """,
                (exam_id,),
            )
            qrows = cur.fetchall()

            for row in qrows:
                qid = row["question_id"]
                qtype = row["question_type"]
                blank_text = None
                selected_a = selected_b = selected_c = selected_d = 0

                if qtype in {"single", "multiple"}:
                    selected_values = request.form.getlist(f"q_{qid}")
                    selected_a, selected_b, selected_c, selected_d = build_choice_flags(selected_values)
                else:
                    blank_text = request.form.get(f"q_{qid}", "").strip() or None

                cur.execute(
                    """
                    INSERT INTO student_answers (
                        score_id, question_id,
                        selected_a, selected_b, selected_c, selected_d,
                        blank_text, is_correct
                    )
                    VALUES (%s, %s, %s, %s, %s, %s, %s, NULL)
                    """,
                    (
                        score_id,
                        qid,
                        selected_a,
                        selected_b,
                        selected_c,
                        selected_d,
                        blank_text,
                    ),
                )

            cur.execute("CALL submit_exam_score(%s)", (score_id,))
        conn.commit()
        flash("Exam submitted and scored.", "success")
    except pymysql.MySQLError as e:
        conn.rollback()
        msg = str(e)
        if hasattr(e, "args") and len(e.args) > 1:
            msg = e.args[1]
        flash(f"Submit failed: {msg}", "danger")
    finally:
        conn.close()

    return redirect(url_for("score_list"))


@app.route("/scores")
@login_required()
def score_list():
    selected_exam_id = request.args.get("exam_id", "").strip()
    exam_options = []
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            if session.get("role") == "admin":
                cur.execute(
                    """
                    SELECT exam_id, exam_name
                    FROM exams
                    ORDER BY exam_id DESC
                    """
                )
                exam_options = cur.fetchall()

                query = """
                    SELECT score_id, student_id AS user_id, username, real_name, exam_id, exam_name, total_score, submit_time
                    FROM v_score_info
                """
                params = []
                if selected_exam_id:
                    query += " WHERE exam_id = %s"
                    params.append(selected_exam_id)
                query += " ORDER BY submit_time DESC"
                cur.execute(query, params)
                scores = cur.fetchall()
            else:
                cur.execute(
                    """
                    SELECT score_id, student_id AS user_id, username, real_name, exam_id, exam_name, total_score, submit_time
                    FROM v_score_info
                    WHERE student_id = %s
                    ORDER BY submit_time DESC
                    """,
                    (session["user_id"],),
                )
                scores = cur.fetchall()
    finally:
        conn.close()

    return render_template(
        "scores.html",
        scores=scores,
        exam_options=exam_options,
        selected_exam_id=selected_exam_id,
    )


if __name__ == "__main__":
    app.run(debug=True)
