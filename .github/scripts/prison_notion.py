"""Publish the private design track to its own child page in the project."""
import json
import os
from pathlib import Path
from urllib.request import Request, urlopen
from uuid import UUID

from sync_notion import publish

PROJECT = "43ecddce53968000bc67e2e76f4a8119"
TITLE = "이정훈 단독 기획 · 감옥의 닷새와 엔딩 분기표"
SOURCE = Path(__file__).resolve().parents[2] / "docs/lee-junghoon/prison.md"


def notion(path, payload=None):
    request = Request(
        "https://api.notion.com/v1/" + path,
        headers={
            "Authorization": "Bearer " + os.environ["NOTION_TOKEN"],
            "Notion-Version": "2026-12-01",
            "Content-Type": "application/json",
        },
        data=json.dumps(payload).encode() if payload else None,
    )
    with urlopen(request, timeout=30) as response:
        return json.load(response)


def children(parent):
    cursor = ""
    while True:
        data = notion(f"blocks/{parent}/children?page_size=100{cursor}")
        for block in data["results"]:
            if block["type"] == "child_page":
                yield block["child_page"]["title"].strip(), block["id"]
        if not data["has_more"]:
            break
        cursor = "&start_cursor=" + data["next_cursor"]


def main():
    markdown = SOURCE.read_text(encoding="utf8").strip()
    if not markdown:
        raise ValueError("Empty prison design")
    pages = dict(children(PROJECT))
    parent = pages.get("이정훈", PROJECT)
    page = pages.get(TITLE)
    if not page and parent != PROJECT:
        page = dict(children(parent)).get(TITLE)
    if not page:
        data = notion("pages", {
            "parent": {"type": "page_id", "page_id": parent},
            "properties": {"title": {"type": "title", "title": [
                {"type": "text", "text": {"content": TITLE}}
            ]}},
            "markdown": markdown,
        })
        page = data["id"]
    else:
        publish(UUID(page), markdown, os.environ["NOTION_TOKEN"])
    result = notion(f"pages/{page}/markdown")
    for marker in ("제5일", "마지막 점호", "빼앗은 자유"):
        if marker not in result["markdown"]:
            raise RuntimeError("Missing ending diagram or test matrix")
    print("Verified prison journal and test matrix")


if __name__ == "__main__":
    main()
