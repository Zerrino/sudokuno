// Page d'ouverture d'une grille partagée : https://sudokuno.app/p/?c=<CODE>&t=<secondes>&h=<indices>
// Aucune requête, aucun traceur. Les paramètres sont validés strictement et n'entrent dans la page que par textContent
// (et, une fois validés, dans le lien sudokuno://). Pas de redirection automatique : sans l'app, Safari afficherait une erreur.
"use strict";

const TEXTS = {
  fr: {
    tagline: "Sudoku gratuit, sans publicité",
    title: "Une grille de Sudoku pour toi",
    titleChallenge: "Un défi Sudoku pour toi",
    level: "Niveau : %s",
    daily: "Sudoku du jour du %s",
    custom: "Grille créée par un joueur ou grille Légende",
    levels: { F: "Facile", M: "Moyen", D: "Difficile", E: "Expert", Z: "Diabolique", X: "Diabolique" },
    challenge: "Temps à battre : %s · %s",
    noHint: "sans indice", oneHint: "1 indice", hints: "%s indices",
    open: "Ouvrir dans Sudokuno",
    store: "Télécharger sur l'App Store",
    openNote: "Si rien ne se passe, Sudokuno n'est pas encore installée sur cet appareil.",
    update: "Cette grille demande la dernière version de Sudokuno.",
    codeTitle: "Code de la grille",
    copy: "Copier", copied: "Code copié", copyFailed: "Sélectionne le code pour le copier.",
    pasteHint: "Dans l'app : Accueil › Grille partagée › coller",
    errorTitle: "Code manquant ou invalide",
    errorText: "Ce lien ne contient pas de code de grille valide. Demande le message complet, ou colle-le dans l'app : Accueil › Grille partagée.",
    help: "Aide", privacy: "Confidentialité",
  },
  en: {
    tagline: "Free Sudoku, no ads",
    title: "A Sudoku puzzle for you",
    titleChallenge: "A Sudoku challenge for you",
    level: "Level: %s",
    daily: "Daily Sudoku of %s",
    custom: "Player-made puzzle or Legend puzzle",
    levels: { F: "Easy", M: "Medium", D: "Hard", E: "Expert", Z: "Diabolical", X: "Diabolical" },
    challenge: "Time to beat: %s · %s",
    noHint: "no hints", oneHint: "1 hint", hints: "%s hints",
    open: "Open in Sudokuno",
    store: "Download on the App Store",
    openNote: "If nothing happens, Sudokuno is not installed on this device yet.",
    update: "This puzzle needs the latest version of Sudokuno.",
    codeTitle: "Puzzle code",
    copy: "Copy", copied: "Code copied", copyFailed: "Select the code to copy it.",
    pasteHint: "In the app: Home › Shared puzzle › paste",
    errorTitle: "Missing or invalid code",
    errorText: "This link does not contain a valid puzzle code. Ask for the full message, or paste it in the app: Home › Shared puzzle.",
    help: "Help", privacy: "Privacy",
  },
  nl: {
    tagline: "Gratis sudoku, zonder advertenties",
    title: "Een sudokupuzzel voor jou",
    titleChallenge: "Een sudoku-uitdaging voor jou",
    level: "Niveau: %s",
    daily: "Sudoku van de dag van %s",
    custom: "Door speler gemaakte puzzel of legendarische puzzel",
    levels: { F: "Makkelijk", M: "Gemiddeld", D: "Moeilijk", E: "Expert", Z: "Duivels", X: "Duivels" },
    challenge: "Te verslaan tijd: %s · %s",
    noHint: "zonder hints", oneHint: "1 hint", hints: "%s hints",
    open: "Openen in Sudokuno",
    store: "Downloaden in de App Store",
    openNote: "Gebeurt er niets, dan is Sudokuno nog niet op dit apparaat geïnstalleerd.",
    update: "Voor deze puzzel heb je de nieuwste versie van Sudokuno nodig.",
    codeTitle: "Puzzelcode",
    copy: "Kopiëren", copied: "Code gekopieerd", copyFailed: "Selecteer de code om hem te kopiëren.",
    pasteHint: "In de app: Start › Gedeelde puzzel › plakken",
    errorTitle: "Code ontbreekt of is ongeldig",
    errorText: "Deze link bevat geen geldige puzzelcode. Vraag het volledige bericht, of plak het in de app: Start › Gedeelde puzzel.",
    help: "Hulp", privacy: "Privacy",
  },
  pt: {
    tagline: "Sudoku gratuito, sem publicidade",
    title: "Uma grelha de Sudoku para ti",
    titleChallenge: "Um desafio de Sudoku para ti",
    level: "Nível: %s",
    daily: "Sudoku do dia de %s",
    custom: "Grelha criada por um jogador ou grelha de Lenda",
    levels: { F: "Fácil", M: "Médio", D: "Difícil", E: "Especialista", Z: "Diabólico", X: "Diabólico" },
    challenge: "Tempo a bater: %s · %s",
    noHint: "sem dicas", oneHint: "1 dica", hints: "%s dicas",
    open: "Abrir no Sudokuno",
    store: "Descarregar na App Store",
    openNote: "Se nada acontecer, o Sudokuno ainda não está instalado neste dispositivo.",
    update: "Esta grelha precisa da versão mais recente do Sudokuno.",
    codeTitle: "Código da grelha",
    copy: "Copiar", copied: "Código copiado", copyFailed: "Seleciona o código para o copiar.",
    pasteHint: "Na app: Início › Grelha partilhada › colar",
    errorTitle: "Código em falta ou inválido",
    errorText: "Esta ligação não contém um código de grelha válido. Pede a mensagem completa, ou cola-a na app: Início › Grelha partilhada.",
    help: "Ajuda", privacy: "Privacidade",
  },
  zh: {
    tagline: "免费数独，无广告",
    title: "给你的一道数独",
    titleChallenge: "给你的数独挑战",
    level: "难度：%s",
    daily: "%s 的每日数独",
    custom: "玩家自制谜题或传奇谜题",
    levels: { F: "简单", M: "中等", D: "困难", E: "专家", Z: "地狱", X: "地狱" },
    challenge: "目标时间：%s · %s",
    noHint: "无提示", oneHint: "1 次提示", hints: "%s 次提示",
    open: "在 Sudokuno 中打开",
    store: "在 App Store 下载",
    openNote: "如果没有反应，说明这台设备尚未安装 Sudokuno。",
    update: "此谜题需要最新版本的 Sudokuno。",
    codeTitle: "谜题代码",
    copy: "复制", copied: "代码已复制", copyFailed: "请选中代码进行复制。",
    pasteHint: "在 App 中：主页 › 分享的谜题 › 粘贴",
    errorTitle: "代码缺失或无效",
    errorText: "此链接不含有效的谜题代码。请向对方索取完整消息，或在 App 中粘贴：主页 › 分享的谜题。",
    help: "帮助", privacy: "隐私",
  },
};

const LOCALES = { fr: "fr", en: "en", nl: "nl", pt: "pt-PT", zh: "zh-Hans" };

function pickLanguage() {
  const wanted = navigator.languages && navigator.languages.length ? navigator.languages : [navigator.language || "en"];
  for (const tag of wanted) {
    const base = String(tag).toLowerCase().split("-")[0];
    if (TEXTS[base]) return base;
  }
  return "en";
}

function fill(template, ...values) {
  let i = 0;
  return template.replace(/%s/g, () => String(values[i++]));
}

function setText(id, text) {
  const el = document.getElementById(id);
  if (el) el.textContent = text;
}

// Code : préfixe SKN1-, lettres, chiffres et tirets seulement, longueur bornée (un code fait au plus 109 caractères).
const CODE = /^SKN1-[0-9A-Z]{1,2}(-[0-9A-Z]{1,8}){1,30}$/;
const SECONDS = /^[0-9]{1,6}$/;
const HINTS = /^[0-9]$/;

function readParams() {
  const q = new URLSearchParams(window.location.search);
  const raw = (q.get("c") || "").trim().toUpperCase();
  const code = raw.length <= 130 && CODE.test(raw) ? raw : null;
  const t = q.get("t"), h = q.get("h");
  let challenge = null;
  if (t !== null && SECONDS.test(t) && Number(t) >= 1 && Number(t) <= 359999) {
    const hints = h !== null && HINTS.test(h) && Number(h) <= 3 ? Number(h) : 0;
    challenge = { seconds: Number(t), hints };
  }
  return { code, challenge };
}

function clock(seconds) {
  const hh = Math.floor(seconds / 3600), mm = Math.floor((seconds % 3600) / 60), ss = seconds % 60;
  const two = (n) => String(n).padStart(2, "0");
  return hh > 0 ? `${hh}:${two(mm)}:${two(ss)}` : `${mm}:${two(ss)}`;
}

// Code B : la grille, puis deux symboles pour la note en dixièmes et deux de contrôle (PuzzleCode.swift). L'app vérifie la note.
function bankTenths(code) {
  const [hi, lo] = [...code.slice(7).replace(/-/g, "").slice(-4, -2)].map((ch) => "0123456789ABCDEFGHJKMNPQRSTVWXYZ".indexOf(ch));
  return hi * 32 + lo;
}

function levelText(code, tr, lang) {
  const letter = code.charAt(5);
  if (tr.levels[letter] && code.charAt(6) === "-") return fill(tr.level, tr.levels[letter]);
  if (letter === "J") {
    const m = /^SKN1-J-([0-9]{4})([0-9]{2})([0-9]{2})$/.exec(code);
    if (!m) return null;
    const date = new Date(Date.UTC(Number(m[1]), Number(m[2]) - 1, Number(m[3])));
    if (isNaN(date.getTime()) || date.getUTCDate() !== Number(m[3])) return null;
    const label = new Intl.DateTimeFormat(LOCALES[lang], { dateStyle: "long", timeZone: "UTC" }).format(date);
    return fill(tr.daily, label);
  }
  if (letter === "C") return tr.custom;
  if (letter === "B") {
    const tenths = bankTenths(code);
    const name = tr.levels["FMDEZ".charAt(Math.floor(tenths / 10) - 1)];
    return name ? fill(tr.level, name + " " + (tenths / 10).toLocaleString(LOCALES[lang], { minimumFractionDigits: 1 })) : null;
  }
  return null;
}

function main() {
  const lang = pickLanguage();
  const tr = TEXTS[lang];
  document.documentElement.lang = LOCALES[lang];
  for (const id of ["tagline", "open", "store", "openNote", "codeTitle", "copy", "copied", "pasteHint",
                    "errorTitle", "errorText", "help", "privacy"]) setText(id, tr[id]);
  setText("store2", tr.store);

  const { code, challenge } = readParams();
  if (!code) {
    document.getElementById("error").hidden = false;
    return;
  }
  setText("title", challenge ? tr.titleChallenge : tr.title);
  document.title = "Sudokuno · " + code;
  const level = levelText(code, tr, lang);
  if (level) { setText("level", level); document.getElementById("level").hidden = false; }
  if (challenge) {
    const hints = challenge.hints === 0 ? tr.noHint : challenge.hints === 1 ? tr.oneHint : fill(tr.hints, challenge.hints);
    setText("challenge", fill(tr.challenge, clock(challenge.seconds), hints));
    document.getElementById("challenge").hidden = false;
  }
  // Lien de l'app (code déjà validé) : ouvert seulement par un geste du joueur.
  const query = challenge ? `?t=${challenge.seconds}&h=${challenge.hints}` : "";
  document.getElementById("open").setAttribute("href", "sudokuno://p/" + encodeURIComponent(code) + query);
  setText("code", code);
  if (code.startsWith("SKN1-B-")) setText("openNote", tr.openNote + " " + tr.update);
  document.getElementById("puzzle").hidden = false;
  document.getElementById("codeBox").hidden = false;

  document.getElementById("copy").addEventListener("click", () => {
    const done = (ok) => {
      setText("copied", ok ? tr.copied : tr.copyFailed);
      document.getElementById("copied").hidden = false;
    };
    if (navigator.clipboard && window.isSecureContext) {
      navigator.clipboard.writeText(code).then(() => done(true), () => done(selectCode()));
    } else {
      done(selectCode());
    }
  });
}

// Repli sans presse-papiers : sélectionne le code pour une copie à la main.
function selectCode() {
  const range = document.createRange();
  range.selectNodeContents(document.getElementById("code"));
  const sel = window.getSelection();
  sel.removeAllRanges();
  sel.addRange(range);
  try { return document.execCommand("copy"); } catch (e) { return false; }
}

main();
