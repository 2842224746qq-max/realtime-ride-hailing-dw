
import hashlib
import re
from pathlib import Path


# ============================================================
# 文件配置
# ============================================================

BASE_DIR = Path(__file__).resolve().parent

INPUT_FILE = BASE_DIR / "02_trip.sql"
OUTPUT_FILE = BASE_DIR / "02_trip_masked.sql"


# ============================================================
# 脱敏工具
# ============================================================

def stable_hash(value, length=8):
    """根据固定内容生成稳定哈希，同一 ID 每次生成结果相同。"""
    raw = str(value).encode("utf-8")
    return hashlib.sha256(raw).hexdigest()[:length]


def sql_unquote(value):
    """读取 SQL 字符串字面量。"""
    value = value.strip()

    if value.upper() == "NULL":
        return None

    if len(value) >= 2 and value[0] == "'" and value[-1] == "'":
        value = value[1:-1]
        value = value.replace("''", "'")
        value = value.replace("\\'", "'")
        value = value.replace("\\\\", "\\")
        return value

    return value


def quote_sql(value):
    """将字符串重新转换为 SQL 字符串。"""
    value = str(value)
    value = value.replace("\\", "\\\\")
    value = value.replace("'", "\\'")
    return f"'{value}'"


def stable_key(table, row_id):
    """生成表和业务 ID 组合键。"""
    return f"{table}:{row_id}"


# ============================================================
# SQL VALUES 解析
# ============================================================

def split_sql_values(text):
    """拆分 VALUES 中的字段，兼容字符串内逗号和括号。"""
    text = text.strip()

    if not (text.startswith("(") and text.endswith(")")):
        raise ValueError("VALUES 格式异常")

    text = text[1:-1]

    values = []
    current = []
    in_string = False
    escaped = False
    depth = 0
    i = 0

    while i < len(text):
        char = text[i]

        if escaped:
            current.append(char)
            escaped = False
            i += 1
            continue

        if char == "\\" and in_string:
            current.append(char)
            escaped = True
            i += 1
            continue

        if char == "'":
            current.append(char)

            if in_string and i + 1 < len(text) and text[i + 1] == "'":
                current.append("'")
                i += 2
                continue

            in_string = not in_string
            i += 1
            continue

        if not in_string:
            if char == "(":
                depth += 1
            elif char == ")":
                depth -= 1
            elif char == "," and depth == 0:
                values.append("".join(current).strip())
                current = []
                i += 1
                continue

        current.append(char)
        i += 1

    if in_string or depth != 0:
        raise ValueError("VALUES 字符串或括号未正确闭合")

    if current:
        values.append("".join(current).strip())

    return values


# ============================================================
# 字段脱敏规则
# ============================================================

SURNAMES = [
    "赵", "钱", "孙", "李", "周", "吴", "郑", "王",
    "冯", "陈", "褚", "卫", "蒋", "沈", "韩", "杨",
    "朱", "秦", "尤", "许", "何", "吕", "施", "张",
    "孔", "曹", "严", "华", "金", "魏", "陶", "姜",
    "谢", "邹", "喻", "柏", "水", "窦", "章", "云",
    "苏", "潘", "葛", "奚", "范", "彭", "郎", "鲁",
    "韦", "昌", "马", "苗", "凤", "花", "方", "俞",
    "任", "袁", "柳", "唐", "罗", "薛", "雷", "贺",
    "倪", "汤", "滕", "殷", "毕", "郝", "安", "常",
    "傅", "卞", "齐", "康", "伍", "余", "元", "顾",
    "孟", "平", "黄", "和", "穆", "萧", "尹", "姚",
    "邵", "湛", "汪", "祁", "毛", "禹", "狄", "米",
    "贝", "明", "臧", "计", "伏", "成", "戴", "宋",
    "庞", "熊", "纪", "舒", "屈", "项", "祝", "董",
    "梁", "杜", "阮", "蓝", "闵", "席", "季", "贾",
    "路", "娄", "江", "童", "颜", "郭", "梅", "林",
    "徐", "高", "卢", "丁", "邓", "姚", "崔", "钟"
]

COMPOUND_SURNAMES = [
    "欧阳", "司马", "上官", "诸葛", "夏侯",
    "东方", "皇甫", "尉迟", "公孙", "慕容",
    "司徒", "令狐", "长孙", "宇文", "轩辕",
    "端木", "南宫", "独孤", "西门", "呼延",
    "拓跋", "百里", "东郭", "闻人", "澹台",
    "公羊", "仲孙", "钟离", "太叔", "申屠",
    "公冶", "宗政", "濮阳", "淳于", "单于",
    "太史", "公良", "左丘", "东门", "第五"
]

# 中文数字与大写数字
VIRTUAL_NAME_CHARS = list(
    "零一二三四五六七八九十"
    "壹贰叁肆伍陆柒捌玖拾"
)


def mask_name(original, key):
    """保留原姓氏，使用中文数字生成稳定的单字名或双字名。"""
    if not original:
        return original

    surname = ""

    # 优先识别复姓
    for item in COMPOUND_SURNAMES:
        if original.startswith(item):
            surname = item
            break

    # 再识别单姓
    if not surname:
        if original[0] in SURNAMES:
            surname = original[0]
        else:
            surname = original[0]

    # 使用稳定哈希决定名字长度和具体字符
    hash_value = int(stable_hash(key, 16), 16)

    # 约 20% 生成单字名，80% 生成双字名
    if hash_value % 5 == 0:
        given_name = VIRTUAL_NAME_CHARS[
            (hash_value // 5) % len(VIRTUAL_NAME_CHARS)
        ]
    else:
        length = len(VIRTUAL_NAME_CHARS)
        first = (hash_value // 5) % length
        second = (hash_value // 100) % length

        given_name = (
            VIRTUAL_NAME_CHARS[first]
            + VIRTUAL_NAME_CHARS[second]
        )

    return surname + given_name

def mask_nickname(user_id):
    """根据用户 ID 生成稳定的虚拟昵称。"""
    if user_id is None or str(user_id).strip() in ("", "NULL"):
        return "虚拟用户"

    return f"用户{stable_hash(user_id, 8)}"

def mask_phone(original, key):
    """保留手机号前三位，替换后八位。"""
    if not original:
        return original

    phone = str(original)

    if len(phone) < 3:
        return phone

    suffix = str(int(stable_hash(key, 8), 16) % 100000000)
    suffix = suffix.zfill(8)

    return phone[:3] + suffix


def mask_email(original, key):
    """替换邮箱用户名，保留原邮箱域名。"""
    if not original:
        return original

    email = str(original)

    if "@" not in email:
        return f"masked{stable_hash(key)}@example.invalid"

    _, domain = email.rsplit("@", 1)

    return f"masked{stable_hash(key)}@{domain}"


def mask_license(original, key):
    """驾驶证号全部替换为虚拟编号。"""
    if not original:
        return original

    return f"TEST-DL-{stable_hash(key, 12).upper()}"


def mask_address(original):
    """保留连续的行政区域信息，替换详细地址。"""
    if not original:
        return original

    address = str(original).strip()

    pattern = (
        r"^((?:[\u4e00-\u9fff]{2,}?"
        r"(?:特别行政区|自治区|自治州|地区|省|市|州|盟|县|区))+)"
    )

    match = re.match(pattern, address)

    if match:
        region = match.group(1)
    else:
        region = "未知区域"

    return region + "虚拟地址"


# ============================================================
# SQL INSERT 脱敏
# ============================================================

INSERT_PATTERN = re.compile(
    r"(\s*INSERT INTO\s+`?(\w+)`?\s*\((.*?)\)\s*VALUES\s*\()"
    r"(.*)"
    r"(\);\s*)$",
    re.IGNORECASE
)


def mask_insert(line):
    match = INSERT_PATTERN.match(line)

    if not match:
        return line

    prefix, table, columns_text, values_text, suffix = match.groups()
    table = table.lower()

    columns = re.findall(r"`([^`]+)`", columns_text)

    values = split_sql_values("(" + values_text + ")")

    if len(columns) != len(values):
        raise ValueError(
            f"{table} 表字段数量不匹配："
            f"列数 {len(columns)}，值数 {len(values)}"
        )

    row = dict(zip(columns, values))

    def get_value(column):
        if column not in row:
            return None
        return sql_unquote(row[column])

    def set_value(column, value):
        if column in row and value is not None:
            row[column] = quote_sql(value)

    # --------------------------------------------------------
    # driver：司机信息
    # --------------------------------------------------------

    if table == "driver":
        driver_id = get_value("driver_id")
        key = stable_key("driver", driver_id)

        set_value("name", mask_name(get_value("name"), key + ":name"))
        set_value("phone", mask_phone(get_value("phone"), key + ":phone"))
        set_value("email", mask_email(get_value("email"), key + ":email"))
        set_value(
            "license_number",
            mask_license(get_value("license_number"), key + ":license")
        )

    # --------------------------------------------------------
    # passenger：乘客信息
    # --------------------------------------------------------

    elif table == "passenger":
        passenger_id = get_value("passenger_id")
        key = stable_key("passenger", passenger_id)

        set_value("name", mask_name(get_value("name"), key + ":name"))
        set_value("phone", mask_phone(get_value("phone"), key + ":phone"))
        set_value("email", mask_email(get_value("email"), key + ":email"))
        set_value("address", mask_address(get_value("address")))

    # --------------------------------------------------------
    # activity / prize：用户昵称
    # --------------------------------------------------------

    elif table in ("activity", "prize"):
        creator_id = get_value("creator_id")
        update_user_id = get_value("update_user_id")

        set_value("nick_name", mask_nickname(creator_id))
        set_value("update_nick_name", mask_nickname(update_user_id))

    # --------------------------------------------------------
    # order：上下车地点
    # city 保留
    # --------------------------------------------------------

    elif table == "order":
        set_value(
            "pickup_location",
            mask_address(get_value("pickup_location"))
        )
        set_value(
            "dropoff_location",
            mask_address(get_value("dropoff_location"))
        )

    # complaint.description 和 review.comment 原样保留
    # record 表原样保留

    new_values = ", ".join(row[column] for column in columns)

    return prefix + new_values + suffix


# ============================================================
# 主程序
# ============================================================

def main():
    if not INPUT_FILE.exists():
        raise FileNotFoundError(f"找不到输入文件：{INPUT_FILE}")

    total_lines = 0
    changed_lines = 0

    print("开始脱敏...")
    print(f"输入文件：{INPUT_FILE}")
    print(f"输出文件：{OUTPUT_FILE}")

    with INPUT_FILE.open("r", encoding="utf-8-sig") as source:
        with OUTPUT_FILE.open("w", encoding="utf-8", newline="") as target:

            for line in source:
                total_lines += 1

                new_line = mask_insert(line)

                if new_line != line:
                    changed_lines += 1

                target.write(new_line)

                if total_lines % 50000 == 0:
                    print(f"已处理 {total_lines:,} 行")

    print("\n脱敏完成！")
    print(f"总行数：{total_lines:,}")
    print(f"处理的 INSERT 行数：{changed_lines:,}")
    print(f"输出文件：{OUTPUT_FILE}")


if __name__ == "__main__":
    main()
