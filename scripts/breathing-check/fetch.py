"""Markings and breathing levels of one group of PSG-Audio patients.

Usage: fetch.py <folder> tune|check <levels tool>
Streams 600...3000 s of each patient's second hour through the tool. The audio
is never written to disk.
"""
import collections
import concurrent.futures
import json
import os
import re
import subprocess
import sys
import urllib.parse
import urllib.request

FOLDER, GROUP, TOOL = sys.argv[1:4]
DATASET = "dust-systems/psg-audio"
FILES = f"https://huggingface.co/datasets/{DATASET}/resolve/main/"
START, END = 600, 3000  # s in the second hour
OFFSET = 3600 + START  # s in the night


def read(url, first=None, last=None):
  headers = {} if first is None else {"Range": f"bytes={first}-{last}"}
  return urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=120)


def markings(path):
  """Events, sleep stages and AHI from a patient's .rml file."""
  text = read(FILES + urllib.parse.quote(path)).read().decode("utf-8-sig")
  found = re.findall(r'<Event Family="Respiratory" Type="(\w+)" Start="([\d.]+)" Duration="([\d.]+)"', text)
  events = [[float(start), float(start) + float(length)] for kind, start, length in found
            if "Apnea" in kind or kind == "Hypopnea"]
  length = float(re.search(r"<Duration>(\d+)</Duration>", text).group(1))
  staging = re.search(r"<UserStaging>(.*?)</UserStaging>", text, re.S)
  stages = [(kind, float(start)) for kind, start in re.findall(r'<Stage Type="(\w+)" Start="([\d.]+)"', staging.group(1))]
  ends = [start for _, start in stages[1:]] + [length]
  asleep = [[start, end] for (kind, start), end in zip(stages, ends) if kind not in ("Wake", "NotScored")]
  hours = sum(end - start for start, end in asleep) / 3600
  return {"length": length, "events": events, "asleep": asleep, "ahi": len(events) / hours}


def split(nights):
  """The same groups every time, spread over the severities. All patients
  under 30 events an hour that aren't in tune are in check: there are few."""
  usable = sorted((n for n in nights if len(nights[n]["parts"]) >= 3 and nights[n]["length"] >= 3600 + END),
                  key=lambda n: nights[n]["ahi"])
  tune = [usable[round((i + 0.5) * len(usable) / 16)] for i in range(16)]
  rest = [n for n in usable if n not in tune]
  mild = [n for n in rest if nights[n]["ahi"] < 30]
  severe = [n for n in rest if nights[n]["ahi"] >= 30]
  count = 48 - len(mild)
  return {"tune": tune, "check": mild + [severe[int((i + 0.5) * len(severe) / count)] for i in range(count)]}


def levels(night, part, out):
  """Streams the room microphone out of an EDF file (1 s records)."""
  url = FILES + urllib.parse.quote(part)
  head = read(url, 0, 8191).read()
  signals = int(head[252:256])
  labels = [head[256 + 16 * i:272 + 16 * i].decode().strip().lower() for i in range(signals)]
  counts = [int(head[256 + signals * 216 + 8 * i:][:8]) for i in range(signals)]
  mic = next(i for i, label in enumerate(labels) if label.startswith("mic"))
  assert float(head[244:252]) == 1 and counts[mic] == 48000, night
  record, before = 2 * sum(counts), 2 * sum(counts[:mic])
  body = int(head[184:192])
  with open(out + ".part", "w") as file:
    tool = subprocess.Popen([TOOL], stdin=subprocess.PIPE, stdout=file)
    audio = read(url, body + START * record, body + END * record - 1)
    for _ in range(END - START):
      data = audio.read(record)
      assert len(data) == record, night
      tool.stdin.write(data[before:before + 96000])
    tool.stdin.close()
    assert tool.wait() == 0
  os.rename(out + ".part", out)


def fetch(night, info):
  out = f"{FOLDER}/{night}.levels"
  for attempt in range(4):
    if os.path.exists(out):
      return
    try:
      levels(night, next(p for p in info["parts"] if "B002" in p), out)
    except Exception as error:
      print(f"{night}: {error!r}, attempt {attempt + 1}", file=sys.stderr)
  if not os.path.exists(out):
    sys.exit(f"{night} could not be fetched")


index = f"{FOLDER}/nights.json"
if not os.path.exists(index):
  names = [f["rfilename"] for f in json.load(read(f"https://huggingface.co/api/datasets/{DATASET}"))["siblings"]]
  parts = collections.defaultdict(list)
  for name in names:
    if name.endswith(".edf"):
      parts[name.split("/")[-2]].append(name)
  with concurrent.futures.ThreadPoolExecutor(8) as pool:
    marked = pool.map(lambda n: markings(f"V3/APNEA_RML/{n}.rml"), parts)
    nights = {n: {**m, "parts": sorted(parts[n])} for n, m in zip(parts, marked)}
  groups = split(nights)
  for night in nights.values():
    # From here on, seconds from the start of the levels.
    night["events"] = [[a - OFFSET, b - OFFSET] for a, b in night["events"] if b > OFFSET and a < OFFSET + END - START]
    night["asleep"] = [[max(a - OFFSET, 0), min(b - OFFSET, END - START)] for a, b in night["asleep"]
                       if b > OFFSET and a < OFFSET + END - START]
  with open(index, "w") as file:
    json.dump({"nights": nights, "groups": groups}, file)

with open(index) as file:
  data = json.load(file)
with concurrent.futures.ThreadPoolExecutor(6) as pool:
  list(pool.map(lambda n: fetch(n, data["nights"][n]), data["groups"][GROUP]))
