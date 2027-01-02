#!/usr/bin/env python3
"""Generate the calculation drills.

Every drill is arithmetic with one right answer that is computed here, not
typed, so a variant cannot be wrong. Ten templates, twenty variants each, both
languages from the same numbers.

Run: python3 content_src/make_drills.py
"""

import json
import math
import pathlib
import random

OUT = pathlib.Path(__file__).resolve().parent / "q_drills.json"

GAL_PER_FT = {  # gallons per foot of pipe, inside diameter in inches
    0.5: 0.0102,
    0.75: 0.0230,
    1.0: 0.0408,
    1.25: 0.0637,
    1.5: 0.0918,
    2.0: 0.1632,
    2.5: 0.2550,
    3.0: 0.3672,
    4.0: 0.6528,
}


def fmt(value, decimals=0):
    if decimals == 0:
        return f"{round(value):,}"
    return f"{value:,.{decimals}f}"


def options(answer, deltas, decimals=0):
    """The right answer plus distractors, as strings, all positive and unique."""
    values = [answer]
    for delta in deltas:
        candidate = answer + delta
        if candidate <= 0:
            candidate = answer + abs(delta)
        if all(abs(candidate - v) > 1e-9 for v in values):
            values.append(candidate)
        if len(values) == 4:
            break
    while len(values) < 4:
        values.append(values[-1] * 1.5 + 1)
    labels = [fmt(v, decimals) for v in values]
    return labels, 0


def build():
    rng = random.Random(20270102)
    out = []
    n = 0

    def add(section, source, en_q, en_choices, ar_q, ar_choices, answer, en_why, ar_why):
        nonlocal n
        n += 1
        # The right answer is not always in the same place: the choices are
        # shuffled here, and the index moves with the right one.
        order = list(range(len(en_choices)))
        rng.shuffle(order)
        answer = order.index(answer)
        en_choices = [en_choices[i] for i in order]
        ar_choices = [ar_choices[i] for i in order]
        out.append({
            "id": f"drill-{n:03d}",
            "section": section,
            "answer": answer,
            "source": source,
            "en": {"q": en_q, "choices": en_choices, "why": en_why},
            "ar": {"q": ar_q, "choices": ar_choices, "why": ar_why},
        })

    # 1. slope drop
    for _ in range(20):
        run = rng.choice([8, 10, 12, 15, 16, 20, 24, 25, 30, 32, 35, 40, 45, 50])
        eighth = rng.random() < 0.4
        rate = 0.125 if eighth else 0.25
        drop = run * rate
        rate_en = "1/8 inch per foot" if eighth else "1/4 inch per foot"
        rate_ar = "ثمن بوصة لكل قدم" if eighth else "ربع بوصة لكل قدم"
        choices, answer = options(drop, [1, -1, 2, -2], 2 if drop % 1 else 0)
        choices = [c.rstrip("0").rstrip(".") if "." in c else c for c in choices]
        add(
            "drain", "IPC 2021 Section 704.1; trade math",
            f"A drain falls at {rate_en} over a {run} foot run. How much does it drop in total?",
            choices,
            f"خط صرف بميل {rate_ar} على مسافة {run} قدمًا. كم يهبط إجمالًا بالبوصة؟",
            choices, answer,
            f"The rate times the run: {run} times {'0.125' if eighth else '0.25'} is {fmt(drop, 2).rstrip('0').rstrip('.')} inches.",
            f"المعدل في الطول: {run} في {'0.125' if eighth else '0.25'} تساوي {fmt(drop, 2).rstrip('0').rstrip('.')} بوصة.",
        )

    # 2. 45 degree offset travel
    for _ in range(20):
        offset = rng.choice([4, 6, 8, 10, 12, 14, 16, 18, 20])
        travel = offset * math.sqrt(2)
        choices, answer = options(travel, [2, -2, 4, -4], 1)
        add(
            "pipes", "Trade math; 45 degree offset constant 1.414",
            f"A pipe offsets {offset} inches on a 45 degree angle. How long is the travel piece, in inches?",
            choices,
            f"أنبوب يُزيح {offset} بوصات بزاوية 45 درجة. كم طول القطعة المائلة بالبوصة؟",
            choices, answer,
            f"Travel is 1.414 times the offset: {offset} times 1.414 is about {fmt(travel, 1)} inches.",
            f"القطعة المائلة تساوي 1.414 ضرب الإزاحة: {offset} في 1.414 تساوي نحو {fmt(travel, 1)} بوصة.",
        )

    # 3. pressure from height
    for _ in range(20):
        height = rng.choice([10, 12, 15, 20, 24, 25, 30, 35, 40, 45, 50])
        psi = height * 0.433
        choices, answer = options(psi, [2, -2, 4, -4], 1)
        add(
            "water", "Trade math; 0.433 psi per foot of elevation",
            f"A fixture is {height} feet above the meter. Ignoring friction, what does the height cost in pressure, in psi?",
            choices,
            f"قطعة صحية على ارتفاع {height} قدمًا فوق العداد. بإهمال الاحتكاك، كم يكلف الارتفاع من الضغط بوحدة psi؟",
            choices, answer,
            f"0.433 psi per foot: {height} times 0.433 is about {fmt(psi, 1)} psi.",
            f"0.433 psi لكل قدم: {height} في 0.433 تساوي نحو {fmt(psi, 1)} psi.",
        )

    # 4. circle area
    for _ in range(20):
        diameter = rng.choice([1, 1.5, 2, 2.5, 3, 4, 6])
        area = math.pi * (diameter / 2) ** 2
        choices, answer = options(area, [3, -2, 6, -4], 1)
        add(
            "math", "Trade math; circle area",
            f"What is the cross-sectional area of a pipe with a {diameter:g} inch inside diameter, in square inches? Use 3.14 for pi.",
            choices,
            f"ما مساحة مقطع أنبوب بقطر داخلي {diameter:g} بوصة، بالبوصة المربعة؟ استخدم 3.14 للنسبة.",
            choices, answer,
            f"Area is 3.14 times the radius squared: 3.14 times {(diameter/2):g} squared is about {fmt(area, 1)} square inches.",
            f"المساحة 3.14 في مربع نصف القطر: 3.14 في مربع {(diameter/2):g} تساوي نحو {fmt(area, 1)} بوصة مربعة.",
        )

    # 5. trench cubic yards
    for _ in range(20):
        length = rng.choice([20, 30, 40, 50, 60, 75, 80, 100])
        width = rng.choice([1.5, 2, 2.5, 3])
        depth = rng.choice([2, 2.5, 3, 4, 5])
        cuft = length * width * depth
        cuyd = cuft / 27
        choices, answer = options(cuyd, [2, -2, 4, -4], 1)
        add(
            "safety", "Trade math; 27 cubic feet per cubic yard",
            f"A trench is {length:g} feet long, {width:g} feet wide and {depth:g} feet deep. How many cubic yards of spoil come out?",
            choices,
            f"خندق بطول {length:g} قدمًا وعرض {width:g} قدمًا وعمق {depth:g} قدمًا. كم ياردة مكعبة من التراب تخرج منه؟",
            choices, answer,
            f"{length:g} times {width:g} times {depth:g} is {fmt(cuft)} cubic feet, and 27 cubic feet make a cubic yard, so about {fmt(cuyd, 1)} cubic yards.",
            f"{length:g} في {width:g} في {depth:g} تساوي {fmt(cuft)} قدمًا مكعبة، و27 قدمًا مكعبة تساوي ياردة مكعبة، فالناتج نحو {fmt(cuyd, 1)} ياردة مكعبة.",
        )

    # 6. tank gallons
    for _ in range(20):
        a = rng.choice([18, 20, 24, 30, 36])
        b = rng.choice([18, 20, 24, 30])
        c = rng.choice([24, 30, 36, 48, 60])
        gallons = a * b * c / 231
        choices, answer = options(gallons, [10, -10, 20, -20], 0)
        add(
            "water", "Trade math; 231 cubic inches per gallon",
            f"A tank measures {a} by {b} by {c} inches inside. About how many gallons does it hold?",
            choices,
            f"خزان بأبعاد داخلية {a} في {b} في {c} بوصة. كم غالونًا يحمل تقريبًا؟",
            choices, answer,
            f"The volume is {a} times {b} times {c} cubic inches, divided by 231: about {fmt(gallons)} gallons.",
            f"الحجم {a} في {b} في {c} بوصة مكعبة، مقسومًا على 231: نحو {fmt(gallons)} غالونًا.",
        )

    # 7. hanger count
    for _ in range(20):
        run = rng.choice([18, 24, 30, 36, 42, 48, 54, 60])
        spacing = rng.choice([4, 5, 6])
        count = int(run / spacing) + 1
        choices, answer = options(count, [1, -1, 2, -2], 0)
        add(
            "pipes", "IPC 2021 Table 308.5; trade math",
            f"A {run} foot run needs a support every {spacing} feet, starting at the first end. How many supports are needed?",
            choices,
            f"مسار بطول {run} قدمًا يحتاج سندًا كل {spacing} أقدام بدءًا من الطرف الأول. كم سندًا يحتاج؟",
            choices, answer,
            f"{run} divided by {spacing} is {int(run/spacing)} spans, and a run of that many spans has {count} supports.",
            f"{run} مقسومًا على {spacing} يساوي {int(run/spacing)} مسافة، والمسار بعدد المسافات هذا له {count} سندًا.",
        )

    # 8. fixture unit totals
    for _ in range(20):
        wc = rng.choice([1, 2, 3])
        lav = rng.choice([1, 2, 4, 6])
        tub = rng.choice([1, 2, 3])
        total = wc * 3 + lav * 1 + tub * 2
        choices, answer = options(total, [2, -2, 4, -4], 0)
        add(
            "drain", "IPC 2021 Table 709.1; trade math",
            f"A branch serves {wc} water closets at 3 fixture units each, {lav} lavatories at 1 each and {tub} bathtubs at 2 each. What is the branch load in fixture units?",
            choices,
            f"فرع يخدم {wc} مرحاضًا بثلاث وحدات لكل واحد، و{lav} مغسلة بوحدة لكل واحدة، و{tub} حوض استحمام بوحدتين لكل واحد. ما حِمل الفرع بوحدات الصرف؟",
            choices, answer,
            f"{wc} times 3 plus {lav} times 1 plus {tub} times 2 is {total} fixture units.",
            f"{wc} في 3 زائد {lav} في 1 زائد {tub} في 2 تساوي {total} وحدة صرف.",
        )

    # 9. gas load totals
    for _ in range(20):
        rng_btu = rng.choice([35, 40, 50, 60, 65, 75])
        wh = rng.choice([30, 38, 40, 50])
        dry = rng.choice([20, 22, 25, 30])
        total = rng_btu * 1000 + wh * 1000 + dry * 1000
        choices, answer = options(total, [10000, -10000, 20000, -20000], 0)
        choices = [c for c in choices]
        add(
            "gas", "Trade math; IFGC 2021 Section 402",
            f"A range is rated {rng_btu},000 Btu/h, a water heater {wh},000 and a dryer {dry},000. What load is the gas line sized for, in Btu/h?",
            choices,
            f"طباخ بقدرة {rng_btu},000 وحدة حرارية في الساعة، وسخان {wh},000، ونشّاف {dry},000. لأي حِمل يُحدَّد مقاس خط الغاز بالوحدة الحرارية في الساعة؟",
            choices, answer,
            f"The line is sized for every appliance it serves: {total:,} Btu/h in total.",
            f"يُحدَّد الخط لمجموع كل الأجهزة التي يخدمها: {total:,} وحدة حرارية في الساعة.",
        )

    # 10. pipe volume
    for _ in range(20):
        size = rng.choice(list(GAL_PER_FT))
        length = rng.choice([10, 15, 20, 25, 30, 40, 50])
        gallons = GAL_PER_FT[size] * length
        choices, answer = options(gallons, [0.2, -0.2, 0.5, -0.5], 1)
        add(
            "drain", "Trade math; pipe capacity",
            f"How much water does {length} feet of {size:g} inch pipe hold, in gallons?",
            choices,
            f"كم يحمل {length} قدمًا من أنبوب بقطر {size:g} بوصة من الماء بالغالون؟",
            choices, answer,
            f"{size:g} inch pipe holds about {GAL_PER_FT[size]:.4f} gallons per foot, so {length} feet holds about {fmt(gallons, 1)} gallons.",
            f"أنبوب {size:g} بوصة يحمل نحو {GAL_PER_FT[size]:.4f} غالون لكل قدم، فـ{length} قدمًا تحمل نحو {fmt(gallons, 1)} غالون.",
        )

    with OUT.open("w", encoding="utf-8") as fh:
        json.dump(out, fh, ensure_ascii=False, indent=1)
    print(f"{len(out)} drills -> {OUT}")


if __name__ == "__main__":
    build()
