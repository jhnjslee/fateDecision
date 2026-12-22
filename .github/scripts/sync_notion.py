import json
import os
import posixpath
import re
import socket
import sys
import time
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen
from uuid import UUID

PAGE_VARIABLES = {
    "AGENTS.md": "NOTION_AGENTS_PAGE_ID",
    "docs/design/README.md": "NOTION_DESIGN_INDEX_PAGE_ID",
    "docs/design/game-design.md": "NOTION_GAME_DESIGN_PAGE_ID",
}
MARKDOWN_LINK = re.compile(r"(\]\()([^\s()#:]+\.md)(#[^\s()]*)?(\))")
RETRYABLE_STATUS = {409, 429, 500, 502, 503, 504, 529}


def rewrite_links(markdown, source, page_ids):
    def replace(match):
        opening, destination, anchor, closing = match.groups()
        target = posixpath.normpath(posixpath.join(posixpath.dirname(source), destination))
        if target not in page_ids:
            return match.group(0)
        # File heading anchors do not map to Notion block IDs.
        return f"{opening}https://www.notion.so/{page_ids[target].hex}{closing}"

    return MARKDOWN_LINK.sub(replace, markdown)


def publish(page_id, markdown, token):
    request = Request(
        f"https://api.notion.com/v1/pages/{page_id}/markdown",
        data=json.dumps({
            "type": "replace_content",
            "replace_content": {"new_str": markdown},
        }).encode("utf-8"),
        headers={
            "Authorization": f"Bearer {token}",
            "Notion-Version": "2026-12-01",
            "Content-Type": "application/json",
        },
        method="PATCH",
    )

    for attempt in range(3):
        delay = 2 ** attempt
        try:
            with urlopen(request, timeout=20) as response:
                if response.status != 200:
                    raise RuntimeError(f"Unexpected Notion HTTP status {response.status}")
                return
        except HTTPError as error:
            retry_after = error.headers.get("Retry-After", "")
            error.close()
            if error.code not in RETRYABLE_STATUS or attempt == 2:
                raise RuntimeError(f"Notion returned HTTP {error.code}") from None
            if retry_after.isdecimal():
                delay = int(retry_after)
        except (URLError, socket.timeout):
            if attempt == 2:
                raise RuntimeError("Could not reach the Notion API") from None
        time.sleep(delay)


def main():
    token = os.environ.get("NOTION_TOKEN", "").strip()
    if not token:
        raise ValueError("Set the NOTION_TOKEN Actions secret")

    page_ids = {}
    for source, variable in PAGE_VARIABLES.items():
        try:
            page_ids[source] = UUID(os.environ.get(variable, "").strip())
        except ValueError:
            raise ValueError(f"Set {variable} to a valid Notion page ID") from None
    if len(set(page_ids.values())) != len(page_ids):
        raise ValueError("Each Markdown file must have its own Notion page ID")

    root = Path(__file__).resolve().parents[2]
    documents = {}
    for source in page_ids:
        markdown = (root / source).read_text(encoding="utf-8")
        if not markdown.strip():
            raise ValueError(f"Refusing to overwrite a Notion page with empty content from {source}")
        documents[source] = rewrite_links(markdown, source, page_ids)

    failures = []
    for source, markdown in documents.items():
        try:
            publish(page_ids[source], markdown, token)
        except RuntimeError as error:
            failures.append(f"{source}: {error}")
        else:
            print(f"Synced {source}")
    if failures:
        raise RuntimeError("\n".join(failures))


if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError, ValueError) as error:
        sys.exit(str(error))
