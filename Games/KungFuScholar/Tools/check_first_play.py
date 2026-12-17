"""Summarize the five consented playtests. Keep the observations outside source control."""
import argparse
import csv
from pathlib import Path
from statistics import median


COLUMNS = ("编号", "首次出拳秒", "漏印次数", "首次破盾尝试", "外部提示次数", "结算或退出位置", "总秒数", "理解登高", "理解破盾")
IDS = tuple("ABCDE")
LOCATIONS = ("小径", "木桩", "竹桥", "观景台", "山楼", "纸鹤", "花廊", "铜獾", "木偶", "师父", "山门", "结算")


def create(path):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("x", newline="", encoding="utf-8-sig") as stream:
        writer = csv.writer(stream)
        writer.writerow(COLUMNS)
        for key in IDS:
            writer.writerow([key] + [""] * (len(COLUMNS) - 1))


def summarize(path):
    with path.open(newline="", encoding="utf-8-sig") as stream:
        reader = csv.reader(stream)
        if tuple(next(reader, [])) != COLUMNS:
            raise ValueError("使用原始表头和列顺序")
        rows = list(reader)
    if len(rows) != 5 or any(len(row) != len(COLUMNS) for row in rows) or sorted(r[0] for r in rows) != list(IDS):
        raise ValueError("需保留 A 到 E 各一行，不要录入姓名或附加列")
    times = []
    finished = independent = 0
    for key, punch, missed, shield, hints, end, elapsed, why, how in rows:
        if not any((punch, missed, shield, hints, end, elapsed, why, how)):
            continue
        if (not all(x.isdecimal() for x in (missed, hints, elapsed)) or int(elapsed) < 1
                or end not in LOCATIONS or shield not in ("拳", "诗诀", "其他", "未尝试")
                or any(x not in ("是", "否", "未答") for x in (why, how))):
            raise ValueError(f"{key} 行不完整或格式不符，请按发行前核对表填写")
        if (punch != "未出拳" and (not punch.isdecimal() or int(punch) > int(elapsed))
                or end == "结算" and (punch == "未出拳" or shield == "未尝试")):
            raise ValueError(f"{key} 行的出拳、破盾或通关记录矛盾")
        finished += 1
        if end == "结算":
            times.append(int(elapsed))
            independent += int(hints) == 0
    midpoint = median(times) if times else None
    print(f"已观察 {finished}/5，通关 {len(times)}，独立通关 {independent}。")
    if midpoint is not None:
        print(f"所有通关者首次通关中位数 {midpoint / 60:.2f} 分钟。")
    if finished < 5:
        print("样本未齐，不能判定。")
        return 2
    passed = independent >= 4 and 480 <= midpoint <= 720
    print("本轮通关人数与时长达到设计目标。" if passed else "需回看退出点、探索、战斗选择和读诗反馈。")
    return 0 if passed else 1


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--init", action="store_true", help="生成匿名空表，拒绝覆盖已有文件")
    parser.add_argument("file", nargs="?", type=Path, default=Path(__file__).resolve().parents[1] /
                        "Documents/TestReports/first-play.csv")
    args = parser.parse_args()
    try:
        if args.init:
            create(args.file)
            print(args.file)
        else:
            raise SystemExit(summarize(args.file))
    except (OSError, ValueError, csv.Error) as error:
        parser.error(str(error))
