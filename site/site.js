// Accueil : grille jouable avec l'indice en trois étapes de l'app (zone, case, chiffre), thèmes et symboles.
// Aucune requête, aucun enregistrement : tout est oublié en quittant la page.
"use strict";

const play = document.getElementById("play");
const T = JSON.parse(play.dataset.strings);
const GIVENS = [...play.dataset.givens].map(Number);
const cells = [...document.querySelectorAll(".cell")];
const $ = (id) => document.getElementById(id);

const row = (i) => Math.floor(i / 9), col = (i) => i % 9, box = (i) => Math.floor(i / 27) * 3 + Math.floor((i % 9) / 3);
const ALL = [...Array(81).keys()];
const UNITS = [row, col, box].flatMap((f) => [...Array(9).keys()].map((n) => ALL.filter((i) => f(i) === n)));
const PEERS = ALL.map((i) => ALL.filter((j) => j !== i && (row(i) === row(j) || col(i) === col(j) || box(i) === box(j))));

const candidates = (v, i) => v[i] ? [] : [1, 2, 3, 4, 5, 6, 7, 8, 9].filter((d) => PEERS[i].every((j) => v[j] !== d));

// Même ordre que l'app (LogicalSolver) : singleton nu, puis singleton caché en commençant par les blocs.
function nextMove(v) {
  const c = ALL.map((i) => candidates(v, i));
  const naked = ALL.find((i) => c[i].length === 1);
  if (naked !== undefined) return { kind: "naked", cell: naked, digit: c[naked][0], unit: 18 + box(naked) };
  for (const u of [18, 19, 20, 21, 22, 23, 24, 25, 26, ...Array(18).keys()]) {
    for (let d = 1; d <= 9; d++) {
      const spots = UNITS[u].filter((i) => c[i].includes(d));
      if (spots.length === 1) return { kind: "hidden", cell: spots[0], digit: d, unit: u };
    }
  }
  return null;
}

// La grille de départ (niveau Facile) se résout avec les seuls singletons.
const SOLUTION = GIVENS.slice();
for (let m; (m = nextMove(SOLUTION));) SOLUTION[m.cell] = m.digit;

let values = GIVENS.slice();
let selected = null;
let hint = null;   // { kind, cell, digit, unit }
let stage = 0;     // 1 : zone ; 2 : case
let next = null;   // action du bouton de l'indice

function say(title, text, action, run) {
  $("coachTitle").textContent = title;
  $("coachText").textContent = text;
  $("coachNext").textContent = action;
  next = run;
}

function regionText(u) {
  const n = String(u % 9 + 1);
  return (u >= 18 ? T.look : u >= 9 ? T.lookCol : T.lookRow).replace("%s", n);
}

function askHint() {
  const wrong = ALL.find((i) => values[i] && values[i] !== SOLUTION[i]);
  if (wrong !== undefined) return showMistake(wrong);
  hint = nextMove(values);
  stage = 1;
  selected = null;
  say(T[hint.kind], regionText(hint.unit), T.showCell, () => {
    stage = 2;
    selected = hint.cell;
    say(T[hint.kind], T[hint.kind + "Text"], T.reveal, () => put(hint.cell, hint.digit));
    draw();
  });
  draw();
}

function showMistake(i) {
  hint = null;
  say(T.wrongTitle, T.wrongText, T.fix, () => { values[i] = 0; selected = i; idle(); draw(); });
  draw();
}

function idle() { hint = null; say(T.idleTitle, T.idleText, T.hint, askHint); }

function restart() { values = GIVENS.slice(); selected = null; askHint(); }

function put(i, d) {
  if (GIVENS[i] || values[i] === d) return;
  const answered = hint && hint.cell === i ? hint : null;
  values[i] = d;
  selected = i;
  if (d === 0) { idle(); return draw(); }
  if (d !== SOLUTION[i]) return showMistake(i);
  hint = null;
  if (values.every((v, k) => v === SOLUTION[k])) say(T.doneTitle, T.doneText, T.again, restart);
  else if (answered) say(T.itIs.replace("%s", d), T[answered.kind + "Why"], T.next, askHint);
  else say(T.goodTitle, T.goodText, T.hint, askHint);
  draw(i);
}

function draw(placed) {
  const v = selected === null ? 0 : values[selected];
  cells.forEach((el, i) => {
    const d = values[i], bad = d !== 0 && d !== SOLUTION[i];
    const on = (name, yes) => el.classList.toggle(name, Boolean(yes));
    on("wrong", bad);
    on("target", hint && stage === 2 && hint.cell === i);
    on("region", hint && UNITS[hint.unit].includes(i) && !(stage === 2 && hint.cell === i));
    on("selected", !hint && !bad && selected === i);
    on("same", !hint && !bad && selected !== i && v && d === v);
    on("related", !hint && !bad && selected !== null && selected !== i && !(v && d === v) && PEERS[selected].includes(i));
    on("placed", placed === i);
    const shown = el.firstElementChild ? Number(el.firstElementChild.dataset.d) : 0;
    if (shown !== d) {
      el.textContent = "";
      if (d) {
        const g = document.createElement("span");
        g.className = "g"; g.dataset.d = d; g.textContent = d;
        el.append(g);
      }
    }
    const state = d === 0 ? T.empty : GIVENS[i] ? T.given.replace("%s", d) : bad ? `${d}, ${T.wrong}` : String(d);
    el.setAttribute("aria-label", `${T.cell.replace("%r", row(i) + 1).replace("%c", col(i) + 1)}, ${state}`);
    el.setAttribute("aria-selected", String(selected === i));
    el.tabIndex = i === (selected ?? 0) ? 0 : -1;
  });
}

function select(i) {
  selected = i;
  // Choisir une autre case que celle de l'indice le referme.
  if (hint && stage === 2 && hint.cell !== i) idle();
  draw();
}

cells.forEach((el, i) => el.addEventListener("click", () => select(i)));
$("coachNext").addEventListener("click", () => next());
play.querySelectorAll("[data-key]").forEach((b) => b.addEventListener("click", () => {
  if (selected !== null) put(selected, Number(b.dataset.key));
}));
$("board").addEventListener("keydown", (e) => {
  if (e.metaKey || e.ctrlKey || e.altKey) return;
  const i = cells.indexOf(document.activeElement);
  if (i < 0) return;
  const move = { ArrowUp: row(i) > 0 && -9, ArrowDown: row(i) < 8 && 9, ArrowLeft: col(i) > 0 && -1, ArrowRight: col(i) < 8 && 1 }[e.key];
  if (move !== undefined) {
    e.preventDefault();
    if (move) { select(i + move); cells[i + move].focus(); }
  } else if (/^[1-9]$/.test(e.key)) {
    put(i, Number(e.key));
  } else if (e.key === "Backspace" || e.key === "Delete" || e.key === "0") {
    e.preventDefault();
    put(i, 0);
  }
});

// Thèmes et symboles : toute la page suit.
function choose(attribute, name, standard) {
  const buttons = [...document.querySelectorAll(`[${attribute}]`)];
  buttons.forEach((b) => b.addEventListener("click", () => {
    const value = b.getAttribute(attribute);
    if (value === standard) delete document.documentElement.dataset[name];
    else document.documentElement.dataset[name] = value;
    buttons.forEach((o) => o.setAttribute("aria-pressed", String(o === b)));
  }));
}
choose("data-set-theme", "theme", "indigo");
choose("data-set-sym", "sym", "digits");

askHint();
