"""Pages people can land on from a web search: one page per hard-to-read station (難読駅), plus a list page.

Called from build_site.py. Everything is made from stations.json and the NANDOKU list inside ekiate.html, so the
pages never say anything the game's own data does not say. Each page is a one-question reading quiz that leads
into the game (../?play=nandoku).
"""
import hashlib, html, json, os, re
from urllib.parse import quote

E = html.escape

CSS = """
:root{color-scheme:light;--bg:#eef0ec;--surface:#fbfbf8;--ink:#1b232c;--muted:#5d6873;--rule:#d5d9d3;--line:#1f7a5c;--stamp:#c0392f}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.7 "Hiragino Sans","Yu Gothic",system-ui,sans-serif}
main{max-width:560px;margin:0 auto;padding:16px 16px 40px}a{color:var(--line)}
.top{display:flex;justify-content:space-between;align-items:center;gap:8px;margin-bottom:12px}
.top a.logo{font-weight:900;font-size:1.4rem;color:var(--ink);text-decoration:none;letter-spacing:.06em}
.crumb{font-size:.8rem;color:var(--muted)}
h1{font-size:1.25rem;line-height:1.4;margin:8px 0 12px}h2{font-size:1.05rem;margin:28px 0 8px}
.sign{background:var(--surface);border:2px solid var(--rule);border-radius:10px;overflow:hidden;text-align:center}
.sign .nm{font-size:clamp(2.4rem,13vw,4rem);font-weight:900;letter-spacing:.08em;padding:18px 8px 2px;line-height:1.2}
.sign .yo{color:var(--muted);letter-spacing:.3em;padding-bottom:12px;min-height:2.2em}
.sign .band{background:var(--line);color:#fff;display:flex;justify-content:space-between;padding:6px 12px;font-weight:700;font-size:.9rem;gap:8px}
.q{font-weight:700;margin:18px 0 8px}
.opts{display:grid;grid-template-columns:1fr 1fr;gap:8px}
.opts button{font:inherit;font-weight:700;font-size:1.05rem;padding:14px 6px;border:2px solid var(--rule);border-radius:10px;background:var(--surface);color:var(--ink);cursor:pointer}
.opts button.ok{border-color:var(--line);background:var(--line);color:#fff}.opts button.ng{border-color:var(--stamp);color:var(--stamp)}
.opts button:disabled{cursor:default}
.judge{font-weight:900;font-size:1.15rem;margin:12px 0 0;min-height:1.7em}
details.ans{margin-top:12px;background:var(--surface);border:1px solid var(--rule);border-radius:10px;padding:10px 14px}
details.ans summary{cursor:pointer;font-weight:700}
dl{display:grid;grid-template-columns:auto 1fr;gap:4px 14px;margin:10px 0 0}dt{color:var(--muted);font-size:.9rem}dd{margin:0}
.cta{display:block;text-align:center;background:var(--line);color:#fff;font-weight:900;font-size:1.1rem;text-decoration:none;border-radius:12px;padding:16px 10px;margin:22px 0 8px}
.cta small{display:block;font-weight:400;font-size:.8rem;opacity:.9}
.sub{display:block;text-align:center;font-size:.95rem}
.chips{display:flex;flex-wrap:wrap;gap:8px;padding:0;margin:0;list-style:none}
.chips a{display:block;background:var(--surface);border:1px solid var(--rule);border-radius:999px;padding:4px 14px;text-decoration:none;color:var(--ink);font-weight:700}
.next{display:flex;justify-content:space-between;gap:10px;margin-top:20px;font-weight:700}
footer{margin-top:36px;font-size:.75rem;color:var(--muted);line-height:1.6}
"""


def build(root, out, cfg, url, version):
    data = json.load(open(os.path.join(root, "stations.json"), encoding="utf-8"))
    lines, sts = data["lines"], data["stations"]
    src = open(os.path.join(root, "ekiate.html"), encoding="utf-8").read()
    m = re.search(r'const NANDOKU = Object\.fromEntries\("([^"]+)"', src)
    assert m, "NANDOKU list not found in ekiate.html"
    wrong = dict((p.split(":")[0], p.split(":")[1].split(",")) for p in m.group(1).split("|"))
    base = lambda n: re.sub(r"（.*）$", "", n)

    picks = []
    for name in wrong:
        i = next((i for i, s in enumerate(sts) if base(s["n"]) == name and s.get("y")), None)
        if i is not None:
            picks.append((name, i))
    picks.sort(key=lambda p: sts[p[1]]["k"])          # best-known (most passengers) first
    names = [p[0] for p in picks]
    href = lambda n: quote(n) + ".html"
    ga = cfg.get("analytics_html", "")
    site = cfg["title"]
    dirout = os.path.join(out, "nandoku")
    os.makedirs(dirout)

    def head(title, desc, path):
        return f"""<!doctype html>
<html lang="ja"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{E(title)}</title>
<meta name="description" content="{E(desc)}">
<link rel="canonical" href="{url}nandoku/{path}">
<meta property="og:type" content="article"><meta property="og:title" content="{E(title)}">
<meta property="og:description" content="{E(desc)}"><meta property="og:url" content="{url}nandoku/{path}">
<meta property="og:image" content="{url}assets/og.png"><meta name="twitter:card" content="summary_large_image">
<meta name="theme-color" content="#1f7a5c"><link rel="icon" href="../assets/favicon-32.png" sizes="32x32">
<style>{CSS}</style>
{ga}
</head><body><main>
<div class="top"><a class="logo" href="../">{E(site)}</a><a href="./">難読駅の一覧</a></div>
"""

    foot = f"""<footer>駅名・路線・読みは、「国土数値情報（鉄道データ）」「国土数値情報（駅別乗降客数データ）」（国土交通省）を加工して作成し、読みがなは Wikidata（CC0）を利用して一部を補っています。路線名は一部を通称に置きかえています。<br>
<a href="../">{E(site)}</a> ・ <a href="../privacy.html">利用規約・プライバシー</a></footer>
</main>
<script>
function ev(n,p){{try{{if(window.gtag)gtag("event",n,p||{{}})}}catch(e){{}}}}
document.querySelectorAll("a.cta,a.sub").forEach(a=>a.addEventListener("click",()=>ev("landing_to_game",{{to:a.dataset.to||""}})));
</script>
</body></html>
"""

    for n_i, (name, i) in enumerate(picks):
        s = sts[i]
        yomi = s["y"]
        opts = [yomi] + wrong[name][:3]
        opts.sort(key=lambda o: hashlib.md5((name + o).encode()).hexdigest())
        my_lines = [lines[x] for x in s["l"]]
        nb = []
        for group in s.get("nb", []):
            for j in group:
                nm = sts[j]["n"]
                if nm not in nb:
                    nb.append(nm)
        first = [sts[j]["n"] for j in (s.get("nb") or [[]])[0]][:2]
        left, right = (first + ["", ""])[:2]
        same = [n for n, j in picks if n != name and set(sts[j]["l"]) & set(s["l"])][:12]
        prev_n, next_n = names[n_i - 1], names[(n_i + 1) % len(names)]
        title = f"「{name}」駅の読み方は？ 難読駅クイズ｜{site}"
        desc = f"{'・'.join(my_lines[:3])}の{name}駅、読めますか？ 4つの中から読み方をえらぶ1問クイズ。答えのあとに、通っている路線ととなりの駅も確認できます。"
        body = f"""<p class="crumb">首都圏の難読駅 {n_i + 1} / {len(picks)}</p>
<h1>「{E(name)}」駅の読み方は？</h1>
<div class="sign"><div class="nm">{E(name)}</div><div class="yo" id="yo">？？？</div>
<div class="band"><span>{'← ' + E(left) if left else ''}</span><span>{'' if not right else E(right) + ' →'}</span></div></div>
<p class="q">正しい読み方を1つえらんでください。</p>
<div class="opts">{''.join(f'<button type="button"{" data-ok" if o == yomi else ""}>{E(o)}</button>' for o in opts)}</div>
<p class="judge" id="judge" aria-live="polite"></p>
<details class="ans" id="ans"><summary>答えと、この駅のこと</summary>
<dl><dt>読み方</dt><dd><b>{E(yomi)}</b></dd>
<dt>路線</dt><dd>{E('・'.join(my_lines))}（{len(my_lines)}路線）</dd>
<dt>鉄道会社</dt><dd>{E('・'.join(s['o']))}</dd>
{f"<dt>となりの駅</dt><dd>{E('・'.join(nb))}</dd>" if nb else ""}
<dt>乗降客数</dt><dd>首都圏 {s['k']:,}位 / {len(sts):,}駅</dd></dl></details>
<a class="cta" data-to="nandoku" href="../?play=nandoku&amp;utm_source=nandoku_page&amp;utm_medium=landing">難読駅クイズに挑戦する<small>毎日5問・無料・登録なし</small></a>
<a class="sub" data-to="daily" href="../?utm_source=nandoku_page&amp;utm_medium=landing">今日の駅を当てるパズル「{E(site)}」を遊ぶ</a>
{f'<h2>同じ路線の難読駅</h2><ul class="chips">' + ''.join(f'<li><a href="{href(n)}">{E(n)}</a></li>' for n in same) + '</ul>' if same else ''}
<div class="next"><a href="{href(prev_n)}">← {E(prev_n)}</a><a href="{href(next_n)}">{E(next_n)} →</a></div>
<script>
document.querySelectorAll(".opts button").forEach(b=>b.addEventListener("click",()=>{{
  const ok=b.hasAttribute("data-ok");
  document.querySelectorAll(".opts button").forEach(x=>{{x.disabled=true;if(x.hasAttribute("data-ok"))x.classList.add("ok")}});
  if(!ok)b.classList.add("ng");
  document.getElementById("judge").textContent=ok?"正解！ 「{E(yomi)}」です。":"残念… 正解は「{E(yomi)}」です。";
  document.getElementById("yo").textContent="{E(yomi)}";
  document.getElementById("ans").open=true;
  try{{if(window.gtag)gtag("event","landing_answer",{{correct:ok?1:0}})}}catch(e){{}}
}}));
</script>
"""
        open(os.path.join(dirout, name + ".html"), "w", encoding="utf-8").write(head(title, desc, href(name)) + body + foot)

    # the list page
    title = f"首都圏の難読駅 {len(picks)}駅 読み方クイズ｜{site}"
    desc = f"首都圏の読みにくい駅名を{len(picks)}駅あつめました。駅名をえらぶと、4つの中から読み方を当てる1問クイズができます。"
    body = f"""<h1>首都圏の難読駅 {len(picks)}駅 読み方クイズ</h1>
<p>読めそうで読めない駅名を、首都圏から{len(picks)}駅あつめました。駅名をえらぶと、4つの中から読み方を当てる1問クイズが始まります。乗り降りする人の多い駅から順に並べています。</p>
<a class="cta" data-to="nandoku" href="../?play=nandoku&amp;utm_source=nandoku_page&amp;utm_medium=landing">難読駅クイズに挑戦する<small>毎日5問・無料・登録なし</small></a>
<h2>駅名から選ぶ</h2>
<ul class="chips">{''.join(f'<li><a href="{href(n)}">{E(n)}</a></li>' for n in names)}</ul>
<a class="sub" data-to="daily" style="margin-top:24px" href="../?utm_source=nandoku_page&amp;utm_medium=landing">今日の駅を当てるパズル「{E(site)}」を遊ぶ</a>
"""
    open(os.path.join(dirout, "index.html"), "w", encoding="utf-8").write(head(title, desc, "") + body + foot)

    # sitemap: the game, the list and every station page
    day = f"{version[:4]}-{version[4:6]}-{version[6:8]}"
    locs = [url, url + "nandoku/"] + [url + "nandoku/" + href(n) for n in names]
    open(os.path.join(out, "sitemap.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        + "".join(f"<url><loc>{E(l)}</loc><lastmod>{day}</lastmod></url>\n" for l in locs) + "</urlset>\n")
    return len(picks)
