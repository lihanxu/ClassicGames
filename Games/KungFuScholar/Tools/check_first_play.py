"""Summarize the five consented playtests. Keep the observations outside source control."""
import argparse
import csv
from pathlib import Path
from statistics import median


COLUMNS = ("编号", "首次出拳秒", "漏印次数", "首次破盾尝试", "外部提示次数", "结算或退出位置", "总秒数", "理解登高", "理解破盾")
DETAIL = ("编号", "回跳依据", "花廊路线", "首次高掌应对", "画笺数", "熟练独立通关秒")
RIVER = ("编号", "首翼", "灯窟路线", "迷路次数", "飞拳误触", "接力中断", "反弹次数", "诗笺数",
         "镇水狮受伤", "追舟重试", "外部提示次数", "结束区域", "首玩秒", "熟练独立通关秒")
RIVER_STOPS = ("芦岸", "双铃渡", "云栈", "灯窟", "断峡", "镇水台", "追舟", "结算")
IDS = tuple("ABCDE")
LOCATIONS = ("小径", "木桩", "竹桥", "观景台", "山楼", "纸鹤", "花廊", "铜獾", "木偶", "师父", "山门", "结算")


def create(path, columns=COLUMNS):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("x", newline="", encoding="utf-8-sig") as stream:
        writer = csv.writer(stream)
        writer.writerow(columns)
        for key in IDS:
            writer.writerow([key] + [""] * (len(columns) - 1))


def read_rows(path, columns):
    with path.open(newline="", encoding="utf-8-sig") as stream:
        reader = csv.reader(stream)
        if tuple(next(reader, [])) != columns:
            raise ValueError("使用原始表头和列顺序")
        rows = list(reader)
    if len(rows) != 5 or any(len(row) != len(columns) for row in rows) or sorted(r[0] for r in rows) != list(IDS):
        raise ValueError("需保留 A 到 E 各一行，不要录入姓名或附加列")
    return rows


def summarize_river(path):
    first, replay, stops = [], [], []
    independent = 0
    totals = [0] * 8
    for key, wing, route, *fields in read_rows(path, RIVER):
        if not any([wing, route, *fields]):
            continue
        *counts, end, elapsed, again = fields
        if (wing not in ("云栈", "灯窟", "未到达") or route not in ("上层", "下层", "两条", "未到达")
                or end not in RIVER_STOPS or not all(x.isdecimal() for x in counts)
                or int(counts[4]) > 3 or not elapsed.isdecimal() or int(elapsed) < 1
                or (again and (not again.isdecimal() or int(again) < 1))
                or (end in RIVER_STOPS[4:] and "未到达" in (wing, route))):
            raise ValueError(f"{key} 行请检查区域、路线、计数与用时")
        stops.append(end)
        totals = [n + int(x) for n, x in zip(totals, counts)]
        if end == "结算":
            first.append(int(elapsed))
            independent += int(counts[-1]) == 0
        if again:
            replay.append(int(again))
    print(f"已观察 {len(stops)}/5，通关 {len(first)}，独立通关 {independent}。")
    print("各项合计 " + "，".join(f"{label} {n}" for label, n in zip(RIVER[3:11], totals)))
    print("退出位置 " + "，".join(s for s in stops if s != "结算"))
    for name, values in (("首玩通关", first), ("熟练独立通关", replay)):
        if values:
            print(f"{name} {len(values)} 人，中位数 {median(values)/60:.2f} 分钟。")
    if len(stops) < len(IDS):
        return 2
    if independent < 4 or not 480 <= median(first) <= 720:
        return 1
    if not replay:
        return 2
    return 0 if 180 <= median(replay) <= 300 else 1


def summarize_detail(path):
    times = []
    understood = grounded = observed = 0
    routes = {"高路": 0, "地面": 0, "两条": 0}
    for key, clue, route, action, pages, replay in read_rows(path, DETAIL):
        if not any((clue, route, action, pages, replay)):
            continue
        if (clue not in ("诗句", "提示", "试跳", "未到达", "未答")
                or route not in (*routes, "未到达")
                or action not in ("站稳", "起跳", "其他", "未到达")
                or pages not in ("0", "1", "2", "3")
                or replay and (not replay.isdecimal() or int(replay) < 1)):
            raise ValueError(f"{key} 行请按发行前核对表填写首关观察项")
        observed += 1
        understood += clue == "诗句"
        grounded += action == "站稳"
        if route in routes:
            routes[route] += 1
        if replay:
            times.append(int(replay))
    print(f"已观察 {observed}/5，依据诗句回跳 {understood}，首次高掌站稳 {grounded}。")
    print("花廊首玩 " + "，".join(f"{k} {v}" for k, v in routes.items()))
    if times:
        midpoint = median(times)
        print(f"熟练独立通关 {len(times)} 人，中位数 {midpoint / 60:.2f} 分钟。")
        print("中位数在 3～5 分钟内。" if 180 <= midpoint <= 300 else "中位数偏离 3～5 分钟。")
    else:
        print("尚无熟练独立通关记录。")
    print("本表仅作观察，不替代首次通关统计与发行验收。")
    return 0 if observed == len(IDS) and times else 2


def summarize(path):
    rows = read_rows(path, COLUMNS)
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
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--river", action="store_true", help="一苇渡江首玩与复玩")
    mode.add_argument("--detail", action="store_true", help="分开记录重制关卡的路线选择和熟练时长")
    parser.add_argument("file", nargs="?", type=Path)
    args = parser.parse_args()
    if args.file is None:
        name = "river-play.csv" if args.river else "bamboo-observations.csv" if args.detail else "first-play.csv"
        args.file = Path(__file__).resolve().parents[1] / "Documents/TestReports" / name
    try:
        if args.init:
            create(args.file, RIVER if args.river else DETAIL if args.detail else COLUMNS)
            print(args.file)
        else:
            summarize_file = summarize_river if args.river else summarize_detail if args.detail else summarize
            raise SystemExit(summarize_file(args.file))
    except (OSError, ValueError, csv.Error) as error:
        parser.error(str(error))
