// Accueil en anglais : envoie vers la version française un visiteur dont le navigateur préfère le français.
// Rien n'est enregistré. Le lien « English » de la page française ajoute ?en, qui coupe cette redirection.
"use strict";
(() => {
  if (document.documentElement.lang !== "en" || new URLSearchParams(location.search).has("en")) return;
  const first = (navigator.languages || [navigator.language]).map((l) => String(l).slice(0, 2).toLowerCase())
    .find((l) => l === "fr" || l === "en");
  if (first === "fr") location.replace("fr/" + location.search + location.hash);
})();
