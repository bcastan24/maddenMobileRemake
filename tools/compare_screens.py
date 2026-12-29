"""Build a local review page after Godot runs with -- --verify-shots."""
from pathlib import Path
from html import escape
import os
import sys

root = Path(__file__).resolve().parents[1]
refs = root / "replica" / "screens"
shots = (Path(sys.argv[1]) if len(sys.argv) > 1 else
         Path(os.environ["APPDATA"]) / "Godot" / "app_userdata" / "Gridiron Classic" / "shots")
shots = shots.resolve()
pairs = [
    ("S01", "01_splash", "Opening screen"),
    ("S01b", "16_login", "Account selection"),
    ("S02", "18_select", "Team selection"),
    ("S02b", "17_name", "Coach name"),
    ("S03", "19_drawer", "Side menu"),
    ("S05", "24_map", "Live events map"),
    ("S06", "02_live_events", "Live event cards"),
    ("S07", "defense", "Defense"),
    ("S07b", "03_lineup", "Offense"),
    ("S07c", "special", "Special teams"),
    ("S10", "SETS", "Sets"),
    ("S10b", "21_detail", "Set details"),
    ("S11", "04_store", "Store"),
    ("S12", "07_pack_reveal", "Pack reveal"),
    ("S12b", "20_backs", "Card backs"),
    ("S13", "AUCTIONS", "Auctions"),
    ("S16", "HEAD TO HEAD", "Head to head"),
    ("S16b", "12_matchup", "Matchup"),
    ("S18", "SEASON", "Season"),
    ("S19", "LEAGUES", "League hub"),
    ("S20", "25_tourney", "League tournament"),
    ("S21", "15_long_pass", "Long pass"),
    ("S21b", "08_playcall_types", "Play categories"),
    ("S22-gameplay-passing", "06_3d_gameplay", "Passing"),
    ("S22-gameplay-reference", "14_close", "Sideline close-up"),
    ("S22-kicking-meter", "22_kick", "Field goal"),
    ("S24", "23_rewards", "Game rewards"),
]
page = """<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Gridiron Classic · Screen comparisons</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#101215;color:#f9f9fa;font:16px system-ui}
header{position:sticky;top:0;z-index:2;background:#191d22;border-bottom:1px solid #41474e;padding:14px 3%;display:flex;gap:16px;align-items:center;flex-wrap:wrap}
h1{font-size:19px;margin:0 auto 0 0}button,select{color:white;background:#283440;border:1px solid #52606c;padding:8px 12px;border-radius:4px}
main{padding:0 3% 5%}section{scroll-margin-top:84px;margin:34px 0 64px}
h2{font-size:22px}small{color:#7ec2ff;margin-right:14px}
.pair{display:grid;grid-template-columns:1fr 1fr;gap:12px}
figure{margin:0;min-width:0}figcaption{font-size:13px;letter-spacing:2px;color:#bdc6d1;margin-bottom:8px}
a{display:block;background:#060708;aspect-ratio:16/9;overflow:hidden;position:relative}
img{width:100%;height:100%;object-fit:contain;display:block}
.crop .ref img{position:absolute;max-width:none;width:114.286%;height:126.985%;left:-6.47%;top:-9.13%;object-fit:fill}
.crop .narrow img{width:114.286%;left:-6.47%;clip-path:inset(0 16.5%)}
.crop .video img{width:129%;height:143%;left:-2%;top:-10%;clip-path:inset(0 21% 0 0)}
@media(max-width:800px){.pair{grid-template-columns:1fr}section{scroll-margin-top:140px}}
</style><body class="crop"><header><h1>Gridiron Classic · 27 screen comparisons</h1>
<select aria-label="Jump to screen" onchange="location.hash=this.value">"""
for index, (_, _, label) in enumerate(pairs):
    page += f'<option value="view{index}">{index+1:02} · {escape(label)}</option>'
page += """</select><button onclick="document.body.classList.toggle('crop');this.textContent=document.body.classList.contains('crop')?'Show full references':'Crop video borders'">Show full references</button></header><main>"""
for index, (prefix, name, label) in enumerate(pairs):
    pattern = prefix + ("*.png" if prefix.startswith("S22") else "-*.png")
    reference, = refs.glob(pattern)
    render = shots / (name + ".png")
    if not render.exists():
        raise FileNotFoundError(render)
    page += f'<section id="view{index}"><h2><small>{index+1:02}</small>{escape(label)}</h2><div class="pair">'
    kind = "video" if index == 24 else ("narrow" if index in (7,8,9,15,18) else "")
    for caption, path, cls in [("REFERENCE",reference,"ref "+kind),("GODOT BUILD",render,"")]:
        url = path.as_uri()
        page += f'<figure><figcaption>{caption}</figcaption><a class="{cls}" href="{url}" target="_blank"><img loading="lazy" alt="{escape(label)} {caption}" src="{url}"></a></figure>'
    page += "</div></section>"
out = root / "replica" / "screen-comparison.html"
out.write_text(page + "</main></body></html>", encoding="utf-8")
print(out)

