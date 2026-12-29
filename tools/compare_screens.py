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
    ("S10b", "33_set", "Set details"),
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
    ("S03b","34_league_menu","League navigation"),
    ("S08","27_swap","Player attributes"),
    ("S08b","28_compare","Bench comparison"),
    ("S09","29_sale","Sell items"),
    ("S10c","21_detail","Domination set"),
    ("S11b","04_store","Pack carousel"),
    ("S12c","32_collectibles","Collectible rewards"),
    ("S12d","32_collectibles","Mixed pack"),
    ("S13b","AUCTIONS","Auction listings"),
    ("S13c","30_search","Auction search"),
    ("S13d","31_positions","Position selection"),
    ("S14","promo_defense","Upgraded defense"),
    ("S14b","promo_offense","Upgraded offense"),
    ("S14c","promo_offense","Program cards"),
    ("S21c","35_run","Run plays"),
    ("S22b","36_presnap","Pre-snap formation"),
    ("S22c","37_rush","Goal-line run"),
    ("S22d","13_runner","Juke"),
    ("S22e","38_tackle","Tackle"),
    ("S22f","39_defense","User defense"),
    ("S22g","41_formation","Field goal formation"),
    ("S22h","40_return","Kickoff return"),
]
pairs.sort()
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
.crop .portrait img{width:122.25%;height:250.4%;left:-9.4%;top:-16.1%}
.crop .video img{width:129%;height:143%;left:-2%;top:-10%;clip-path:inset(0 21% 0 0)}
@media(max-width:800px){.pair{grid-template-columns:1fr}section{scroll-margin-top:140px}}
</style><body class="crop"><header><h1>Gridiron Classic · 49 screen comparisons</h1>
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
    if prefix in ("S08","S10c","S12c","S12d","S14","S14b","S14c","S21c","S22b","S22c","S22d","S22e","S22f","S22g","S22h"):
        kind = "portrait"
    elif prefix in ("S07","S07b","S07c","S13","S13b","S18"):
        kind = "narrow"
    elif prefix in ("S03b","S22-gameplay-reference"):
        kind = "video"
    else:
        kind = ""
    for caption, path, cls in [("REFERENCE",reference,"ref "+kind),("GODOT BUILD",render,"")]:
        url = path.as_uri()
        page += f'<figure><figcaption>{caption}</figcaption><a class="{cls}" href="{url}" target="_blank"><img loading="lazy" alt="{escape(label)} {caption}" src="{url}"></a></figure>'
    page += "</div></section>"
out = root / "replica" / "screen-comparison.html"
out.write_text(page + "</main></body></html>", encoding="utf-8")
print(out)

