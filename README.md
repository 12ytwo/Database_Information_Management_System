
# 在线考试系统
数据库系统期末工程项目
Time：2026fall

本项目是一个基于 Flask + MySQL 开发的小型在线考试系统，采用 B/S 架构，支持教师端题目管理、试卷管理、成绩查询，以及学生端在线答题和成绩查询。下面是对项目结构和工程报告的说明：

## 一、根目录文件说明

- `app.py`
  Flask 主程序入口文件。
  负责系统路由、页面跳转、题目管理、试卷管理、学生交卷、成绩查询以及事务删除等主要业务逻辑。

- `db.py`
  数据库连接文件。
  使用 `pymysql.connect(...)` 完成 Python 后端与 MySQL 数据库之间的连接。

- `requirements.txt`
  Python 依赖文件。
  使用 `pip install -r requirements.txt` 安装项目运行所需依赖。

- `.env.example`
  数据库连接配置示例文件。

- `README.md`
  项目说明文件。

- `templates文件夹`
  `templates/` 文件夹中存放的是 Flask 使用的 HTML 页面模板。

- `static 文件夹说明`
  `static/` 文件夹中存放系统前端使用的静态资源。包括系统全局样式文件和页面中使用的校徽图片资源。

- `sql文件夹`
  `sql/` 文件夹中存放数据库初始化和功能演示所需的 SQL 文件。包括：
    - `sql/create.sql`建表脚本。

    - `sql/trigger.sql`触发器脚本。

    - `sql/store.sql`存储过程脚本。

    - `sql/view.sql`视图脚本。

    - `sql/data.sql`测试数据脚本。

    - `sql/delete.sql`事务删除示例脚本。

## 二、运行方法

### 1. 安装依赖

在项目目录下执行：

```bash
pip install -r requirements.txt
```

### 2. 创建数据库

在 MySQL 中执行：

```sql
CREATE DATABASE online_exam_system CHARACTER SET utf8mb4;
```

### 3. 初始化数据库

按以下顺序执行 SQL 文件：

1. `sql/create.sql`
2. `sql/trigger.sql`
3. `sql/store.sql`
4. `sql/view.sql`
5. `sql/data.sql`

### 4. 配置数据库连接

将 `.env.example` 复制为 `.env`，并根据本机数据库环境修改参数。

### 5. 启动项目

在项目目录下执行：

```bash
python app.py
```

浏览器访问：

```text
http://127.0.0.1:5000
```

## 三、演示账号

- 教师账号：
  `admin / 123456`

- 学生账号：
  `2412266 / 123456`

## 四、工程作业报告
  AI使用说明已放在报告附录中。

## 五、github
  项目已上传到我的Github：https://github.com/12ytwo/Database_Information_Management_System
