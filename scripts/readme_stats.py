"""Draws docs/readme/stats.svg from live GitHub data and fills OWNER/REPO in README.md."""
import json, os, urllib.request

repo = os.environ.get("GITHUB_REPOSITORY", "OWNER/REPO")


def get(path):
    headers = {"Accept": "application/vnd.github+json", "User-Agent": "readme-stats"}
    if os.environ.get("GITHUB_TOKEN"):
        headers["Authorization"] = "Bearer " + os.environ["GITHUB_TOKEN"]
    with urllib.request.urlopen(urllib.request.Request("https://api.github.com" + path, headers=headers)) as r:
        return json.load(r)


def card(values):
    out = ['<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="180" viewBox="0 0 1000 180" role="img" aria-label="Repository statistics">',
           "<style>text{font-family:'Segoe UI',system-ui,sans-serif;text-anchor:middle}"
           ".eq{transform-box:fill-box;transform-origin:bottom;animation:eq .8s ease-in-out infinite alternate}"
           ".c{animation:up .7s ease-out both}"
           "@keyframes eq{from{transform:scaleY(.2)}}@keyframes up{from{opacity:0;translate:0 24px}}</style>"]
    colors = ["#facc15", "#22d3ee", "#a78bfa", "#f472b6"]
    for i, ((label, value), color) in enumerate(zip(values, colors)):
        out.append(f'<g transform="translate({5 + i * 250},5)"><g class="c" style="animation-delay:{i * .15}s">'
                   '<rect width="240" height="170" rx="20" fill="#0a0a0a" stroke="#262626"/>')
        for b in range(19):
            h = 14 + (b * 7 + i * 5) % 30
            out.append(f'<rect class="eq" x="{24 + b * 10}" y="{156 - h}" width="6" height="{h}" rx="3" fill="{color}" opacity=".35" style="animation-delay:-{(b * 3 % 11) / 10}s"/>')
        out.append(f'<text x="120" y="72" font-size="48" font-weight="800" fill="{color}">{value}</text>'
                   f'<text x="120" y="100" font-size="13" letter-spacing="3" fill="#a1a1a1">{label}</text></g></g>')
    out.append("</svg>")
    return "".join(out)


def main():
    info = get(f"/repos/{repo}")
    user = get(f"/users/{repo.split('/')[0]}")
    with open("docs/readme/stats.svg", "w", encoding="utf-8") as f:
        f.write(card([("STARS", info["stargazers_count"]), ("FORKS", info["forks_count"]),
                      ("WATCHERS", info["subscribers_count"]), ("PUBLIC REPOS", user["public_repos"])]))
    with open("README.md", encoding="utf-8") as f:
        text = f.read()
    with open("README.md", "w", encoding="utf-8") as f:
        f.write(text.replace("OWNER/REPO", repo).replace("cd REPO_NAME", "cd " + repo.split("/")[1]))


if __name__ == "__main__":
    main()
