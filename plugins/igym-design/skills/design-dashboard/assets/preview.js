// Offline example only. When restyling a site, bind the classes and ARIA states to its own router and controls.
(() => {
  "use strict";
  const $ = selector => document.querySelector(selector);
  const all = selector => [...document.querySelectorAll(selector)];
  const root = document.body;
  const light = matchMedia("(prefers-color-scheme: light)");
  const mobile = matchMedia("(max-width: 860px)");
  const storageKey = "atlas-preview-theme";
  let choice;
  try { choice = localStorage.getItem(storageKey); } catch { /* Storage can be disabled on file URLs. */ }
  function theme() {
    const day = choice ? choice === "light" : light.matches;
    root.dataset.ivTheme = day ? "light" : "dark";
    $("#sun").style.display = day ? "" : "none";
    $("#moon").style.display = day ? "none" : "";
    $("#theme").setAttribute("aria-label", day ? "Switch to dark mode" : "Switch to light mode");
    all("[data-color]").forEach(card => {
      card.querySelector("span").textContent = getComputedStyle(root).getPropertyValue("--iv-" + card.dataset.color).trim();
    });
  }
  $("#theme").onclick = () => {
    choice = root.dataset.ivTheme === "dark" ? "light" : "dark";
    try { localStorage.setItem(storageKey, choice); } catch { /* In-memory choice remains active. */ }
    theme();
  };
  light.addEventListener("change", theme);

  const menu = $(".iv-menu"), search = $(".iv-search");
  const links = all(".iv-nav a");
  function drawer(open, restore = false) {
    open = open && mobile.matches;
    root.toggleAttribute("data-iv-open", open);
    menu.setAttribute("aria-expanded", String(open));
    menu.setAttribute("aria-label", open ? "Close navigation" : "Open navigation");
    $("#sections").inert = mobile.matches && !open;
    $("#main").inert = open;
    if (restore && mobile.matches) menu.focus();
  }
  menu.onclick = () => {
    const open = !root.hasAttribute("data-iv-open");
    drawer(open);
    if (open) (links.find(a => a.matches("[aria-current]") && !a.hidden) || links.find(a => !a.hidden) || search).focus();
  };
  $(".iv-scrim").onclick = () => drawer(false, true);
  mobile.addEventListener("change", () => drawer(false));
  document.addEventListener("keydown", e => {
    if (e.key === "Escape" && root.hasAttribute("data-iv-open")) {
      e.preventDefault();
      drawer(false, true);
    }
  });
  search.oninput = () => {
    const q = search.value.trim().toLowerCase();
    for (const a of links) a.hidden = ![a.textContent, a.hash.slice(1), a.parentElement.querySelector("h2").textContent]
      .some(v => v.toLowerCase().includes(q));
    for (const group of all(".iv-nav-group")) group.hidden = !group.querySelector("a:not([hidden])");
    $("#no-match").hidden = links.some(a => !a.hidden);
    if (mobile.matches) drawer(true);
  };
  search.onkeydown = e => {
    if (e.key === "Enter") links.find(a => !a.hidden)?.click();
  };

  const descriptions = {
    overview: "Explore individual controls or open a full page to see how they work together.",
    colors: "Switch themes in the header to compare text, background, and accent colors in light and dark modes.",
    type: "Page titles, category labels, introductions, and body text use the same system font.",
    buttons: "A solid accent fill highlights the primary action. Secondary buttons use a neutral background.",
    segment: "Choose one date range at a time. The summary updates with your selection.",
    chips: "Choose one or more file formats. Select a format again to remove the filter.",
    floating: "The canvas shows through the floating toolbar. A solid background marks the active tool.",
    cards: "Each card pairs a title with a short description. Click anywhere on the card to open it.",
    disclosure: "Use expandable panels for notes, source code, and less common questions.",
    gallery: $("#lead").textContent,
    favorites: "View the assets you starred during this session. Select a star again to remove a favorite."
  };
  $("#cards").innerHTML = links.filter(a => !["#cards", "#overview"].includes(a.hash)).map(a =>
    `<a class="iv-card" href="${a.hash}"><b>${a.textContent}</b><span>${descriptions[a.hash.slice(1)]}</span></a>`).join("");
  $("#swatches").innerHTML = ["bg","panel","raised","line","ink","muted","accent","link","on-accent"].map(key =>
    `<div class="iv-card" data-color="${key}"><i class="demo-swatch" style="background:var(--iv-${key})"></i><b>--iv-${key}</b><span></span></div>`).join("");
  $("#source").textContent = $('.iv-field').outerHTML;
  theme();

  // Local artwork keeps the example usable from file:// without the original site.
  const repeat = (n, fn) => Array.from({length:n}, (_, i) => fn(i)).join("");
  const art = [
    ["orbit","Orbit","geometry","#142849", `<g fill="none" stroke="#7dcaff" stroke-width="2.6">${repeat(10, i => `<ellipse cx="160" cy="84" rx="84" ry="28" transform="rotate(${i*12-54} 160 84)"/>`)}</g><circle cx="160" cy="84" r="10" fill="#daf0ff"/>`],
    ["dusk","Dusk","nature","#ffe3b4", '<circle cx="160" cy="85" r="52" fill="#ff7944"/><path d="M0 110Q72 47 157 106T320 92V168H0" fill="#d15a38"/><path d="M0 143Q62 168 159 117T320 91V168H0" fill="#803047"/><path d="M0 122Q77 88 165 138T320 119V168H0" fill="#392843"/>'],
    ["echo","Echo","lines","#2a2044", `<g stroke="#c0a5ff" stroke-width="3" fill="none">${repeat(15,i => `<path d="M-10 ${i*6+77} C60 ${i*6-96} 128 ${i*6+167} 195 ${i*6+12} S285 ${i*6+95} 330 ${i*6-12}"/>`)}</g>`],
    ["petal","Petal","nature","#123b38", `<g fill="#7fdfac">${repeat(16,i=>`<ellipse cx="160" cy="46" rx="7.5" ry="31" transform="rotate(${i*22.5} 160 84)"/>`)}</g><circle cx="160" cy="84" r="18" fill="#ffdf85"/>`],
    ["ribbon","Ribbon","lines","#f0c5d3", `<g stroke="#a93460" fill="none" stroke-width="2.8" stroke-linejoin="round">${repeat(12,i=>`<path d="M${36+i*6} 122l60-90 64 104 62-93"/>`)}</g>`],
    ["stack","Stack","geometry","#242b14", `<g stroke="#bfe362" stroke-width="2.3" fill="#242b14">${repeat(7,i=>`<path d="M160 ${70-i*9}l86 36-86 36-86-36z" ${i===6?'fill="#c6f432"':''}/>`)}</g>`]
  ];
  const star = '<svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linejoin="round" stroke-width="1.9"><path d="m12 2 3.1 6.4 7 .9-5.1 5 1.2 7-6.2-3.4-6.2 3.4 1.2-7-5.1-5 7-.9Z"/></svg>';
  const download = '<svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"><path d="M12 3v12m-5-5 5 5 5-5M4 15v5h16v-5"/></svg>';
  const items = $(".demo-items"), favorites = new Set(["orbit","dusk"]);
  let page;
  items.innerHTML = art.map(([id,name,category,bg,shape]) => {
    const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 168" width="320" height="168"><path fill="${bg}" d="M0 0h320v168H0z"/>${shape}</svg>`;
    const uri = "data:image/svg+xml;charset=utf-8," + encodeURIComponent(svg);
    return `<article class="demo-item" data-id="${id}" data-kind="${category}">
      <img class="demo-art" src="${uri}" alt="${name}">
      <div class="demo-meta"><b>${name}<small>SVG</small></b>
        <button type="button" class="iv-icon" aria-label="Favorite ${name}" aria-pressed="${favorites.has(id)}">${star}</button>
        <a class="iv-icon" download="${id}.svg" aria-label="Download ${name}" href="${uri}">${download}</a>
      </div></article>`;
  }).join("");
  function filter() {
    const category = $('[data-choice="category"] [aria-pressed="true"]').value;
    const saved = page === "favorites";
    let n = 0;
    for (const item of items.children) {
      item.hidden = (saved && !favorites.has(item.dataset.id)) || (category !== "all" && item.dataset.kind !== category);
      if (!item.hidden) n++;
    }
    $("#counter").textContent = `· ${n} ${n === 1 ? "asset" : "assets"}`;
    $("#empty").hidden = n !== 0;
    $("#empty-text").textContent = favorites.size ? "No favorites in this category." : "You have no favorites yet.";
    $("#collection").textContent = saved ? "All assets" : `View favorites (${favorites.size})`;
    $("#collection").href = saved ? "#gallery" : "#favorites";
  }
  items.onclick = e => {
    const btn = e.target.closest("button");
    if (!btn) return;
    const id = btn.closest("article").dataset.id;
    if (!favorites.delete(id)) favorites.add(id);
    btn.setAttribute("aria-pressed", String(favorites.has(id)));
    filter();
    if (btn.closest("article").hidden) (items.querySelector("article:not([hidden]) button") || $("#reset")).focus();
  };
  $("#reset").onclick = () => { $('[data-choice="category"] button').click(); location.hash = "gallery"; };
  for (const options of all("[data-choice]")) options.onclick = e => {
    const btn = e.target.closest("button");
    if (!btn) return;
    for (const b of options.querySelectorAll("button")) b.setAttribute("aria-pressed", String(b === btn));
    const key = options.dataset.choice;
    if (key === "category") filter();
    else if (key === "period") $("#period-result").textContent = `Last ${btn.value} days`;
    else if (key === "tool") $("#tool-result").textContent = `${btn.value} selected`;
    else items.dataset[key] = btn.value;
  };
  $("#formats").onclick = e => {
    const b = e.target.closest("button");
    if (!b) return;
    b.setAttribute("aria-pressed", String(b.getAttribute("aria-pressed") !== "true"));
    const active = all('#formats [aria-pressed="true"]').map(b => b.textContent);
    $("#formats-result").textContent = active.length ? "Selected " + active.join(", ") : "All formats";
  };
  function savedState(saved) {
    $("#action-result").textContent = saved ? "Settings saved" : "Unsaved changes";
    $("#save").disabled = saved;
    $("#undo").disabled = !saved;
  }
  $("#save").onclick = () => savedState(true);
  $("#undo").onclick = () => savedState(false);
  function route() {
    const current = links.find(a => a.hash === location.hash) || links.find(a => a.hash === "#gallery");
    for (const a of links) a.removeAttribute("aria-current");
    current.setAttribute("aria-current","page");
    page = current.hash.slice(1);
    for (const panel of all("[data-page]")) panel.hidden = !panel.dataset.page.split(" ").includes(page);
    $("#group").textContent = current.parentElement.querySelector("h2").textContent;
    $("#title").textContent = current.textContent;
    $("#lead").textContent = descriptions[page];
    document.title = current.textContent + " · Atlas";
    drawer(false);
    filter();
    window.scrollTo(0,0);
  }
  $(".iv-nav").onclick = event => {
    if (event.target.closest("a")) drawer(false, true);
  };
  window.addEventListener("hashchange", route);
  route();
})();
