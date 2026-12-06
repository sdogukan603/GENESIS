import csv
import json
import math
from pathlib import Path

root = Path(__file__).resolve().parents[1]

with (root / "output/evolution.csv").open() as f:
    data = [
        {k: float(v) for k, v in row.items()}
        for row in csv.DictReader(f)
    ]

if not data:
    raise RuntimeError("Empty evolution dataset")

if not all(math.isfinite(v) for r in data for v in r.values()):
    raise RuntimeError("Non-finite evolution data")

html = r'''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>GENESIS | Engineering Dashboard</title>
<style>
* { box-sizing: border-box; }
body {
    margin: 0;
    background: #080d16;
    color: #e2e8f0;
    font-family: monospace;
}
header {
    padding: 24px 32px;
    border-bottom: 1px solid #253044;
}
h1 {
    color: #76b900;
    letter-spacing: 5px;
    margin: 0 0 8px;
}
.subtitle { color: #94a3b8; }
main {
    max-width: 1500px;
    margin: auto;
    padding: 24px;
}
.metrics {
    display: grid;
    grid-template-columns: repeat(auto-fit,minmax(180px,1fr));
    gap: 12px;
}
.card, .panel {
    background: #101827;
    border: 1px solid #253044;
    border-radius: 8px;
    padding: 20px;
}
.label {
    color: #94a3b8;
    font-size: 12px;
}
.value {
    font-size: 26px;
    color: #76b900;
    margin-top: 12px;
}
.panel { margin-top: 18px; }
canvas {
    display: block;
    width: 100%;
    height: auto;
}
.controls {
    display: flex;
    align-items: center;
    flex-wrap: wrap;
    gap: 16px;
    margin-top: 20px;
}
button {
    background: #76b900;
    color: #080d16;
    border: 0;
    padding: 12px 20px;
    border-radius: 5px;
    font-family: inherit;
    font-weight: bold;
    cursor: pointer;
}
input[type=range] {
    flex: 1;
    accent-color: #76b900;
}
.parameters {
    display: grid;
    grid-template-columns: repeat(auto-fit,minmax(150px,1fr));
    gap: 16px;
    margin-top: 20px;
}
footer {
    color: #94a3b8;
    padding: 24px;
    text-align: center;
    line-height: 1.6;
}
</style>
</head>
<body>
<header>
    <h1>GENESIS</h1>
    <div class="subtitle">
        CUDA ACCELERATED AUTONOMOUS ENGINEERING
    </div>
</header>
<main>
<div class="metrics">
    <div class="card">
        <div class="label">GENERATION</div>
        <div class="value" id="generation"></div>
    </div>
    <div class="card">
        <div class="label">EVALUATIONS</div>
        <div class="value" id="evaluations"></div>
    </div>
    <div class="card">
        <div class="label">DOWNFORCE</div>
        <div class="value" id="downforce"></div>
    </div>
    <div class="card">
        <div class="label">DRAG</div>
        <div class="value" id="drag"></div>
    </div>
    <div class="card">
        <div class="label">FITNESS</div>
        <div class="value" id="fitness"></div>
    </div>
    <div class="card">
        <div class="label">IMPROVEMENT</div>
        <div class="value" id="improvement"></div>
    </div>
</div>

<div class="panel">
    <div class="label">AUTONOMOUS GEOMETRY EVOLUTION</div>
    <canvas id="geometry" width="1200" height="420"></canvas>

    <div class="controls">
        <button id="play">PLAY</button>
        <button id="reset">RESET</button>
        <input type="range" id="slider" min="0" value="0">
        <span id="counter"></span>
    </div>

    <div class="controls">
        <label>
            <input type="checkbox" id="compare" checked>
            Show initial geometry
        </label>
        <label>
            <input type="checkbox" id="rotate" checked>
            Apply angle of attack
        </label>
    </div>

    <div class="parameters">
        <div>
            <div class="label">CAMBER</div>
            <div class="value" id="camber"></div>
        </div>
        <div>
            <div class="label">CAMBER POSITION</div>
            <div class="value" id="position"></div>
        </div>
        <div>
            <div class="label">THICKNESS</div>
            <div class="value" id="thickness"></div>
        </div>
        <div>
            <div class="label">ANGLE OF ATTACK</div>
            <div class="value" id="angle"></div>
        </div>
        <div>
            <div class="label">AERO EFFICIENCY</div>
            <div class="value" id="efficiency"></div>
        </div>
    </div>
</div>

<div class="panel">
    <div class="label">FITNESS CONVERGENCE</div>
    <canvas id="chart" width="1200" height="300"></canvas>
</div>
</main>

<footer>
    GENESIS v0.1.0 | Experimental engineering software<br>
    Thin airfoil theory and approximate drag model.
    Not a validated CFD solver.
</footer>

<script>
const data = __DATA__;
const population = 4096;

const $ = id => document.getElementById(id);
const geometry = $("geometry");
const ctx = geometry.getContext("2d");
const chart = $("chart");
const graph = chart.getContext("2d");

let current = 0;
let timer = null;

$("slider").max = data.length - 1;

function airfoil(g) {
    const upper = [], lower = [];
    const m = g.camber;
    const p = g.position;
    const t = g.thickness;

    for (let i = 0; i <= 512; i++) {
        const x = (1-Math.cos(Math.PI*i/512))/2;

        const yt = 5*t*(
            .2969*Math.sqrt(x)
            -.126*x
            -.3516*x*x
            +.2843*x**3
            -.1036*x**4
        );

        const yc = x < p
            ? m/(p*p)*(2*p*x-x*x)
            : m/(1-p)**2*(1-2*p+2*p*x-x*x);

        const slope = x < p
            ? 2*m/(p*p)*(p-x)
            : 2*m/(1-p)**2*(p-x);

        const theta = Math.atan(slope);

        upper.push([
            x-yt*Math.sin(theta),
            yc+yt*Math.cos(theta)
        ]);

        lower.push([
            x+yt*Math.sin(theta),
            yc-yt*Math.cos(theta)
        ]);
    }

    return upper.concat(lower.reverse());
}

function drawGrid(c, w, h) {
    c.clearRect(0,0,w,h);
    c.strokeStyle = "#1e293b";
    c.lineWidth = 1;

    for(let x=0;x<w;x+=40) {
        c.beginPath();
        c.moveTo(x,0);
        c.lineTo(x,h);
        c.stroke();
    }

    for(let y=0;y<h;y+=40) {
        c.beginPath();
        c.moveTo(0,y);
        c.lineTo(w,y);
        c.stroke();
    }
}

function drawProfile(g, color, fill, dashed=false) {
    const a = $("rotate").checked
        ? g.angle*Math.PI/180 : 0;

    ctx.beginPath();

    airfoil(g).forEach(([x,y],i) => {
        const dx = x-.25;
        const rx = dx*Math.cos(a)-y*Math.sin(a)+.25;
        const ry = dx*Math.sin(a)+y*Math.cos(a);

        const px = 150+rx*900;
        const py = 210+ry*900;

        if(i===0) ctx.moveTo(px,py);
        else ctx.lineTo(px,py);
    });

    ctx.closePath();
    ctx.fillStyle = fill;
    ctx.fill();

    ctx.strokeStyle = color;
    ctx.lineWidth = 2.5;
    ctx.setLineDash(dashed ? [8,6] : []);
    ctx.stroke();
    ctx.setLineDash([]);
}

function drawGeometry(g) {
    drawGrid(ctx,1200,420);

    ctx.strokeStyle = "#475569";
    ctx.setLineDash([8,8]);
    ctx.beginPath();
    ctx.moveTo(80,210);
    ctx.lineTo(1120,210);
    ctx.stroke();
    ctx.setLineDash([]);

    if($("compare").checked) {
        drawProfile(data[0],"#94a3b8","transparent",true);
    }

    drawProfile(g,"#76b900","rgba(118,185,0,.12)");

    ctx.font = "15px monospace";
    ctx.fillStyle = "#76b900";
    ctx.fillText("CURRENT DESIGN",30,35);

    if($("compare").checked) {
        ctx.fillStyle = "#94a3b8";
        ctx.fillText("INITIAL DESIGN (DASHED)",30,60);
    }
}

function drawChart() {
    drawGrid(graph,1200,300);

    const values = data.map(g=>g.fitness);
    const min = Math.min(...values);
    const max = Math.max(...values);
    const range = Math.max(max-min,0.000001);

    const X = i => 90+i/Math.max(data.length-1,1)*1070;
    const Y = v => 250-(v-min)/range*200;

    graph.font = "13px monospace";
    graph.fillStyle = "#94a3b8";

    for(let i=0;i<=4;i++) {
        const v = min+range*i/4;
        graph.fillText(v.toFixed(2),10,Y(v));
    }

    graph.strokeStyle = "#76b900";
    graph.lineWidth = 3;
    graph.beginPath();

    data.forEach((g,i)=>{
        if(i===0) graph.moveTo(X(i),Y(g.fitness));
        else graph.lineTo(X(i),Y(g.fitness));
    });

    graph.stroke();

    graph.strokeStyle = "#e2e8f0";
    graph.lineWidth = 1;
    graph.beginPath();
    graph.moveTo(X(current),30);
    graph.lineTo(X(current),260);
    graph.stroke();

    graph.fillStyle = "#76b900";
    graph.beginPath();
    graph.arc(X(current),Y(data[current].fitness),6,0,2*Math.PI);
    graph.fill();

    graph.fillStyle = "#94a3b8";
    graph.fillText("Generation 0",90,285);
    graph.fillText("Generation "+(data.length-1),1000,285);
}

function render() {
    const g = data[current];

    $("generation").textContent = g.generation;
    $("evaluations").textContent =
        ((g.generation+1)*population).toLocaleString();

    $("downforce").textContent = g.downforce.toFixed(2)+" N";
    $("drag").textContent = g.drag.toFixed(2)+" N";
    $("fitness").textContent = g.fitness.toFixed(3);

    const baseline = data[0].fitness;
    $("improvement").textContent = baseline === 0
        ? "N/A"
        : ((g.fitness-baseline)/Math.abs(baseline)*100)
            .toFixed(2)+"%";

    $("camber").textContent = (g.camber*100).toFixed(2)+"%";
    $("position").textContent = (g.position*100).toFixed(2)+"%";
    $("thickness").textContent = (g.thickness*100).toFixed(2)+"%";
    $("angle").textContent = g.angle.toFixed(2)+" deg";
    $("efficiency").textContent = g.efficiency.toFixed(3);

    $("slider").value = current;
    $("counter").textContent =
        current+" / "+(data.length-1);

    drawGeometry(g);
    drawChart();
}

function stop() {
    clearInterval(timer);
    timer = null;
    $("play").textContent = "PLAY";
}

$("play").onclick = () => {
    if(timer !== null) {
        stop();
        return;
    }

    if(current === data.length-1) current = 0;

    $("play").textContent = "PAUSE";
    render();

    timer = setInterval(()=>{
        if(current >= data.length-1) {
            stop();
            return;
        }
        current++;
        render();
    },80);
};

$("reset").onclick = () => {
    stop();
    current = 0;
    render();
};

$("slider").oninput = e => {
    stop();
    current = Number(e.target.value);
    render();
};

$("compare").onchange = render;
$("rotate").onchange = render;

render();
</script>
</body>
</html>'''

html = html.replace(
    "__DATA__",
    json.dumps(data, allow_nan=False)
)

destination = root / "output/dashboard.html"
destination.write_text(html, encoding="utf-8")

print(f"[PASS] Dashboard generated: {destination}")
print(f"[PASS] Loaded {len(data)} generations")
