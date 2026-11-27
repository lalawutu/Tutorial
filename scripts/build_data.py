#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
build_data.py
批次下載排灣族語音檔到 assets/audio/，並生成 Godot 4 用的 data/questions.json
嚴格保留 CSV 內原始拼寫、大小寫與符號。
"""

import os
import csv
import json
import ssl
import urllib.request
import urllib.parse

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_DIR = os.path.dirname(SCRIPT_DIR)
DATA_DIR = os.path.join(PROJECT_DIR, "data")
AUDIO_DIR = os.path.join(PROJECT_DIR, "assets", "audio")

os.makedirs(AUDIO_DIR, exist_ok=True)
os.makedirs(DATA_DIR, exist_ok=True)

# 繞過本機 SSL 憑證驗證問題
ssl_ctx = ssl._create_unverified_context()

def download_file(url, target_path):
    if os.path.exists(target_path) and os.path.getsize(target_path) > 1000:
        return
    print(f"Downloading: {url} -> {target_path}")
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "Mozilla/5.0 (PaiwanArcadeDownloader/1.0)"}
    )
    with urllib.request.urlopen(req, context=ssl_ctx) as resp, open(target_path, "wb") as f:
        f.write(resp.read())

def read_csv(path):
    rows = []
    with open(path, "r", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for r in reader:
            rows.append({
                "id": int(r["編號"]),
                "paiwan": r["排灣語句"].strip(),
                "audio_url": r["排灣語句音檔網址"].strip(),
                "chinese": r["中文語意"].strip(),
                "note": r.get("備註", "").strip(),
                "source": r.get("來源", "").strip()
            })
    return rows

def main():
    l2_csv = os.path.join(DATA_DIR, "南排5階2課賽跑教學課文與詞彙整理表 - Table 1.csv")
    l3_csv = os.path.join(DATA_DIR, "5階3課豐收對話與詞彙整理 - Table 1.csv")

    l2_raw = read_csv(l2_csv)
    l3_raw = read_csv(l3_csv)

    # 1. 下載音檔
    print("=== 下載第 2 課音檔 ===")
    for item in l2_raw:
        filename = f"l2_{item['id']:02d}.mp3"
        filepath = os.path.join(AUDIO_DIR, filename)
        download_file(item["audio_url"], filepath)
        item["local_audio"] = f"res://assets/audio/{filename}"

    print("=== 下載第 3 課音檔 ===")
    for item in l3_raw:
        filename = f"l3_{item['id']:02d}.mp3"
        filepath = os.path.join(AUDIO_DIR, filename)
        download_file(item["audio_url"], filepath)
        item["local_audio"] = f"res://assets/audio/{filename}"

    # 2. 建構題庫
    # --- 聽音快選 (Listen & Select) ---
    def build_listen_questions(raw_items, lesson_prefix):
        questions = []
        for i, item in enumerate(raw_items):
            correct_text = item["chinese"]
            # 干擾項：挑選同單元其他題目的中文語意
            other_items = [x["chinese"] for j, x in enumerate(raw_items) if j != i]
            # 優先挑長度相近的
            other_items_sorted = sorted(other_items, key=lambda x: abs(len(x) - len(correct_text)))
            distractors = other_items_sorted[:3]

            options = [correct_text] + distractors
            questions.append({
                "id": f"{lesson_prefix}_listen_{item['id']:02d}",
                "type": "listen_and_select",
                "paiwan": item["paiwan"],
                "chinese": item["chinese"],
                "audio": item["local_audio"],
                "prompt": item["paiwan"],
                "correct_answer": correct_text,
                "options": options
            })
        return questions

    # --- 極速填空 (Speed Cloze) ---
    # 嚴格保留排灣語拼寫；填空題保留 3 個選項
    l2_cloze_definitions = [
        {
            "raw_id": 1,
            "target": "ata",
            "distractors": ["kati", "ti"],
            "cloze_sentence": "inu ti Kapi _____ ti Kuliu?"
        },
        {
            "raw_id": 2,
            "target": "kakintuluqan",
            "distractors": ["kakisasingan", "kavuavuan"],
            "cloze_sentence": "i _____ tiamadju."
        },
        {
            "raw_id": 3,
            "target": "djaljaw",
            "distractors": ["qayaw", "tjara"],
            "cloze_sentence": "masasalasalaw tiamadju tu ki tima tja _____ a mintuluq."
        },
        {
            "raw_id": 4,
            "target": "qayaw",
            "distractors": ["vililj", "djaljaw"],
            "cloze_sentence": "tu ki tima tjai _____ ta si kintuluqan?"
        },
        {
            "raw_id": 5,
            "target": "tjara",
            "distractors": ["ayata", "inu"],
            "cloze_sentence": "_____ ti Kuliu."
        },
        {
            "raw_id": 6,
            "target": "zemangazangal",
            "distractors": ["masasalasalaw", "mazelizeli"],
            "cloze_sentence": "ayatua _____ a kicaquan a mintuluq timadju a ljemita ta qadaw."
        },
        {
            "raw_id": 15,
            "target": "kati",
            "distractors": ["ata", "ti"],
            "cloze_sentence": "inu ti Umi _____ Ljebaw?"
        },
        {
            "raw_id": 16,
            "target": "kakisasingan",
            "distractors": ["kakintuluqan", "kavuavuan"],
            "cloze_sentence": "i _____ tiamadju."
        },
        {
            "raw_id": 17,
            "target": "puqizing",
            "distractors": ["djaljaw", "marukuz"],
            "cloze_sentence": "mare masasalasalaw tui tima tja _____ a iqevet."
        },
        {
            "raw_id": 18,
            "target": "vililj",
            "distractors": ["qayaw", "djaljaw"],
            "cloze_sentence": "tu i tima tjai _____ a djemavac?"
        },
        {
            "raw_id": 19,
            "target": "Cunuq",
            "distractors": ["Kuliu", "Kapi"],
            "cloze_sentence": "tjara ti _____."
        },
        {
            "raw_id": 20,
            "target": "vengin",
            "distractors": ["qadaw", "cavilj"],
            "cloze_sentence": "ayata ipaquliqulid a itulu ta semenai timadju a ljemita ta _____."
        }
    ]

    l3_cloze_definitions = [
        {
            "raw_id": 1,
            "target": "qemuma",
            "distractors": ["karakuda", "cinunan"],
            "cloze_sentence": "isan _____ a u ama."
        },
        {
            "raw_id": 2,
            "target": "mazelizeli",
            "distractors": ["zemangazangal", "marukuz"],
            "cloze_sentence": "_____ a karakuda i kavuavuan a ljemita ta qadaw."
        },
        {
            "raw_id": 3,
            "target": "qulu",
            "distractors": ["itung", "padai"],
            "cloze_sentence": "maqadaqadaw a _____ ni madju."
        },
        {
            "raw_id": 4,
            "target": "zalangzangan",
            "distractors": ["vangalj", "qadaw"],
            "cloze_sentence": "tjevetjeveng a itung ni madju ta _____."
        },
        {
            "raw_id": 5,
            "target": "marukuz",
            "distractors": ["mazelizeli", "tjevetjeveng"],
            "cloze_sentence": "na _____ a vangalj na padai tucu a cavilj."
        },
        {
            "raw_id": 6,
            "target": "padruqaqa",
            "distractors": ["marukuz", "kemesa"],
            "cloze_sentence": "djemeli a _____ ta levan ti ama."
        },
        {
            "raw_id": 15,
            "target": "cinunan",
            "distractors": ["ciqan", "temulu"],
            "cloze_sentence": "isan _____ (獵人)"
        },
        {
            "raw_id": 16,
            "target": "ciqan",
            "distractors": ["cinunan", "emunting"],
            "cloze_sentence": "isan i _____ (漁夫)"
        },
        {
            "raw_id": 17,
            "target": "temulu",
            "distractors": ["emunting", "kemesa"],
            "cloze_sentence": "isan _____ (教師)"
        },
        {
            "raw_id": 18,
            "target": "emunting",
            "distractors": ["cinunan", "pucemel"],
            "cloze_sentence": "isan _____ (駕駛)"
        },
        {
            "raw_id": 19,
            "target": "kemesa",
            "distractors": ["pucemel", "temulu"],
            "cloze_sentence": "kisan _____ (廚師)"
        },
        {
            "raw_id": 20,
            "target": "pucemel",
            "distractors": ["kemesa", "emunting"],
            "cloze_sentence": "kisan _____ (醫生)"
        }
    ]

    def build_cloze_questions(definitions, raw_items, lesson_prefix):
        raw_map = {item["id"]: item for item in raw_items}
        questions = []
        for i, df in enumerate(definitions):
            raw = raw_map[df["raw_id"]]
            # 填空題嚴格只給 3 個選項
            options = [df["target"]] + df["distractors"]
            questions.append({
                "id": f"{lesson_prefix}_cloze_{i+1:02d}",
                "type": "speed_cloze",
                "paiwan": raw["paiwan"],
                "chinese": raw["chinese"],
                "audio": raw["local_audio"],
                "cloze_sentence": df["cloze_sentence"],
                "correct_answer": df["target"],
                "options": options
            })
        return questions

    data = {
        "lesson_2": {
            "id": "lesson_2",
            "title": "第2課 賽跑",
            "listen_and_select": build_listen_questions(l2_raw, "l2"),
            "speed_cloze": build_cloze_questions(l2_cloze_definitions, l2_raw, "l2")
        },
        "lesson_3": {
            "id": "lesson_3",
            "title": "第3課 豐收",
            "listen_and_select": build_listen_questions(l3_raw, "l3"),
            "speed_cloze": build_cloze_questions(l3_cloze_definitions, l3_raw, "l3")
        }
    }

    out_file = os.path.join(DATA_DIR, "questions.json")
    with open(out_file, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)

    print(f"成功生成題庫 JSON：{out_file}")
    print(f"第2課 聽音題數: {len(data['lesson_2']['listen_and_select'])}, 填空題數: {len(data['lesson_2']['speed_cloze'])}")
    print(f"第3課 聽音題數: {len(data['lesson_3']['listen_and_select'])}, 填空題數: {len(data['lesson_3']['speed_cloze'])}")

if __name__ == "__main__":
    main()
