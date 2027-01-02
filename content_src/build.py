#!/usr/bin/env python3
"""Build assets/content.json from the question sources in this folder.

Every question here is written for this app. The source line under each
explanation names the code section or the standard the rule comes from, and the
answer index is checked by test/content_test.dart, which reads the built file.

Run: python3 content_src/build.py
"""

import json
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE.parent / "assets" / "content.json"

SECTIONS = [
    {
        "id": "tools",
        "en": "Tools & equipment",
        "ar": "الأدوات والمعدات",
        "icon": "tools",
        "blurbEn": "Hand and power tools, presses, augers and the jobs each one is for",
        "blurbAr": "الأدوات اليدوية والكهربائية والمكابس ومساحير التسليك ووظيفة كل واحدة",
    },
    {
        "id": "pipes",
        "en": "Pipes, fittings & materials",
        "ar": "المواسير والوصلات والمواد",
        "icon": "pipes",
        "blurbEn": "Copper, PEX, PVC, ABS, cast iron, joints, supports and hangers",
        "blurbAr": "النحاس وPEX وPVC وABS والحديد الزهر والوصلات والتثبيت",
    },
    {
        "id": "drain",
        "en": "Drainage, waste & vent",
        "ar": "الصرف والتهوية",
        "icon": "drain",
        "blurbEn": "Traps, slope, fixture units, vents, stacks and cleanouts",
        "blurbAr": "المصائد والميول ووحدات الصرف والتهوية والأعمدة وفتحات التنظيف",
    },
    {
        "id": "water",
        "en": "Water supply & fixtures",
        "ar": "تغذية المياه والقطع الصحية",
        "icon": "water",
        "blurbEn": "Sizing, pressure, water heaters, backflow and fixture installation",
        "blurbAr": "المقاسات والضغط والسخانات ومنع الرجوع وتركيب القطع",
    },
    {
        "id": "gas",
        "en": "Gas piping",
        "ar": "شبكات الغاز",
        "icon": "gas",
        "blurbEn": "Pipe sizing, pressure, testing, venting and carbon monoxide",
        "blurbAr": "مقاسات المواسير والضغط والاختبار والتهوية وأول أكسيد الكربون",
    },
    {
        "id": "safety",
        "en": "Safety & code administration",
        "ar": "السلامة وإدارة الكود",
        "icon": "safety",
        "blurbEn": "Trenching, confined space, PPE, permits, inspections and licensing",
        "blurbAr": "الحفر والأماكن المغلقة ومعدات الوقاية والتصاريح والتفتيش والترخيص",
    },
    {
        "id": "math",
        "en": "Calculations & sizing",
        "ar": "الحسابات والمقاسات",
        "icon": "math",
        "blurbEn": "Slope, offsets, volumes, fixture units and pressure, worked out",
        "blurbAr": "الميول والإزاحات والأحجام ووحدات الصرف والضغط بالحساب",
    },
    {
        "id": "prints",
        "en": "Blueprint reading",
        "ar": "قراءة المخططات",
        "icon": "prints",
        "blurbEn": "Scales, symbols, riser diagrams, isometrics and revisions",
        "blurbAr": "المقاسات والرموز ومخططات الصعود والأيزومترك والمراجعات",
    },
]


def load(name):
    path = HERE / f"{name}.json"
    if not path.exists():
        return []
    with path.open(encoding="utf-8") as fh:
        return json.load(fh)


def main():
    questions = []
    for section in SECTIONS:
        questions.extend(load(f"q_{section['id']}"))
    questions.extend(load("q_drills"))

    lessons = load("lessons")

    seen = set()
    for q in questions:
        if q["id"] in seen:
            raise SystemExit(f"duplicate question id {q['id']}")
        seen.add(q["id"])
        if len(q["en"]["choices"]) != len(q["ar"]["choices"]):
            raise SystemExit(f"{q['id']}: choice counts differ")
        if not 0 <= q["answer"] < len(q["en"]["choices"]):
            raise SystemExit(f"{q['id']}: answer index out of range")

    pack = {
        "revision": "2027.01.02",
        "sections": SECTIONS,
        "questions": questions,
        "lessons": lessons,
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with OUT.open("w", encoding="utf-8") as fh:
        json.dump(pack, fh, ensure_ascii=False, indent=1)
    counts = {s["id"]: sum(1 for q in questions if q["section"] == s["id"]) for s in SECTIONS}
    print(f"{len(questions)} questions, {len(lessons)} lessons -> {OUT}")
    for key, value in counts.items():
        print(f"  {key:8s} {value}")


if __name__ == "__main__":
    sys.exit(main())
