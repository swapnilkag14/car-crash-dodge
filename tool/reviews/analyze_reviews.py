"""Theme analysis of the competitor's low-rated reviews.

Groups reviews into complaint themes by keyword and prints counts, then the
most-liked reviews. Also writes up to 25 example reviews per theme to a JSON
file for reading by hand. Findings are in COMPETITOR_REVIEWS.md.

Usage, from the project root:
  python tool/reviews/analyze_reviews.py [csv] [out_json]
Defaults: competitor_reviews.csv and build/review_themes.json.
"""
import csv
import json
import os
import re
import sys
from collections import Counter, defaultdict

sys.stdout.reconfigure(encoding="utf-8")

path = sys.argv[1] if len(sys.argv) > 1 else "competitor_reviews.csv"
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join("build", "review_themes.json")
os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
rows = list(csv.DictReader(open(path, encoding="utf-8-sig", newline="")))

print("reviews:", len(rows))
print("scores:", Counter(r["score"] for r in rows))
dates = sorted(r["at"] for r in rows if r["at"])
print("date range:", dates[0], "->", dates[-1])
print("languages:", Counter(r["language"] for r in rows).most_common(8))
print("countries:", Counter(r["country"] for r in rows).most_common(8))
print("versions (top):", Counter(r["appVersion"] for r in rows).most_common(8))
print("with dev reply:", sum(1 for r in rows if r["replyContent"].strip()))
lens = [len(r["content"]) for r in rows]
print("avg length:", sum(lens) / len(lens))

THEMES = {
    "ads_too_many": r"\bads?\b|advert|commercial|advertis",
    "ads_after_every_round": r"(after|every|each) (single )?(round|game|level|death|crash|run|time)|every \d+ ?s(ec)?|every few seconds",
    "ads_long_unskippable": r"unskip|can'?t skip|cannot skip|30 ?s(ec)?|45 ?s|minute(s)? (long )?ad|long ads?|ads? (are|is) too long",
    "ad_reward_not_given": r"(watch|watched).{0,40}(didn'?t|did not|never|no).{0,20}(get|give|receive|reward)|reward.{0,30}(not|never|didn'?t)",
    "no_ads_purchase_issue": r"(no ?ads|remove ads|ad ?free).{0,60}(still|paid|bought|purchase)|(paid|bought|purchased).{0,60}(still|ads)",
    "internet_required": r"internet|offline|wifi|wi-fi|data connection|no connection|online",
    "crash_bug_freeze": r"crash(es|ed|ing)? (the app|my|on|every|when|after)|keeps? crashing|freez|stuck|black screen|won'?t (open|load|start)|not (open|load)ing|bug|glitch|lag(gy|s)?\b|frame ?rate|fps",
    "controls": r"control|steer|joystick|turn(ing)?\b|tilt|button|touch|respons|drift",
    "too_hard_unfair": r"too hard|impossible|unfair|cheat|always (die|lose)|can'?t (escape|survive|win)|too (fast|many)|difficult",
    "too_easy_boring_repetitive": r"boring|repetit|same thing|nothing to do|gets old|too easy|no (goal|point|variety)|monoton",
    "pay_to_win_prices": r"pay to win|p2w|expensive|price|\$\d|money|purchase|in-?app|real money|gems?\b|diamonds?\b",
    "progress_grind": r"grind|takes? (forever|too long)|too slow to (earn|unlock)|coins? (are )?(too|so) (few|little|low|hard)|unlock",
    "lost_progress": r"lost (my|all)|progress (was |got )?(lost|gone|reset)|reset(ted)? my|save",
    "misleading_ads": r"mislead|fake|not like the ad|nothing like|false advertis|clickbait|scam",
    "camera_view": r"camera|zoom|view|can'?t see|screen (too )?small|off ?screen",
    "battery_heat_size": r"battery|heat|hot\b|storage|space|\bmb\b|\bgb\b",
    "update_broke": r"(new |latest |recent )?update.{0,40}(broke|worse|ruin|since|after)|after (the )?update",
    "police_wanted": r"police|cop|wanted|stars?\b|helicopter|tank|swat|army",
    "cars_vehicles": r"\bcars?\b|vehicle|skin|garage|upgrade",
    "sound_music": r"sound|music|audio|volume",
    "graphics": r"graphic|visual|ugly|pixel",
    "uninstall": r"uninstall|deleting|deleted|delete this",
}
compiled = {k: re.compile(v, re.I) for k, v in THEMES.items()}

counts = Counter()
weighted = Counter()
examples = defaultdict(list)
untagged = []
for r in rows:
    text = r["content"] or ""
    hit = False
    for k, rx in compiled.items():
        if rx.search(text):
            counts[k] += 1
            weighted[k] += 1 + int(r["thumbsUpCount"] or 0)
            examples[k].append((int(r["thumbsUpCount"] or 0), len(text), text))
            hit = True
    if not hit:
        untagged.append(text)

print("\nTHEME COUNTS (reviews mentioning; weighted = 1 + thumbs-up):")
for k, v in counts.most_common():
    print(f"  {k:28} {v:5}  ({v / len(rows):.0%})  weighted {weighted[k]}")
print("untagged:", len(untagged))

result = {
    k: [t for _, _, t in sorted(ex, key=lambda e: (-e[0], -e[1]))[:25]]
    for k, ex in examples.items()
}
result["_untagged_sample"] = sorted(untagged, key=len, reverse=True)[:60]
json.dump(result, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)

# Most-liked reviews overall
print("\nexamples written to", out)
print("\nTOP 15 MOST-LIKED:")
for r in sorted(rows, key=lambda r: -int(r["thumbsUpCount"] or 0))[:15]:
    print(f"  [{r['thumbsUpCount']} likes, {r['score']}*, v{r['appVersion']}] {r['content'][:300]}")
