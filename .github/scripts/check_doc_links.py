"""Check repository links in tracked Markdown with Python 3 and Pandoc."""

from html.parser import HTMLParser
from pathlib import Path
from subprocess import check_output
from urllib.parse import unquote, urlsplit


ROOT = Path(__file__).resolve().parents[2]


class Page(HTMLParser):
    def __init__(self, path):
        super().__init__()
        self.anchors = set()
        self.links = []
        # Rendering handles GFM heading IDs, tables, raw HTML and fenced code.
        self.feed(check_output(
            ["pandoc", "--sandbox", "--quiet", "--no-highlight",
             "--from=gfm", "--to=html", str(path)],
            text=True,
        ))
        self.close()

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if "id" in attrs:
            self.anchors.add(attrs["id"])
        if tag == "a" and "name" in attrs:
            self.anchors.add(attrs["name"])
        if tag == "a" and "href" in attrs:
            self.links.append(attrs["href"])
        if tag == "img" and "src" in attrs:
            self.links.append(attrs["src"])


def main():
    tracked = check_output(["git", "ls-files", "-z"], cwd=ROOT, text=True)
    files = {ROOT / name for name in tracked.split("\0") if name}
    pages = {path: Page(path) for path in sorted(files) if path.suffix == ".md"}
    checked = 0
    errors = []
    for path, page in pages.items():
        for link in page.links:
            url = urlsplit(link)
            if url.scheme or url.netloc:
                continue  # No requests to external sites.
            checked += 1
            base = ROOT if url.path.startswith("/") else path.parent
            target = (base / unquote(url.path.lstrip("/"))).resolve() if url.path else path
            if target not in files or not target.is_file():
                reason = "missing file"
            elif url.fragment and target in pages and unquote(url.fragment) not in pages[target].anchors:
                reason = "missing section"
            else:
                continue
            errors.append(f"{path.relative_to(ROOT)} → {link} ({reason})")
    if errors:
        raise SystemExit("\n".join(errors))
    print(f"Checked {checked} local links and images in {len(pages)} Markdown files.")


if __name__ == "__main__":
    main()
