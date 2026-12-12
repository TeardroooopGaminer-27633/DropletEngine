/* =========================================================
   site_section_creator.js
   Builds the sections for DROPLET ENGINE (CodeParty only).
   ========================================================= */

(function () {
  const DEFAULT_CONFIG = {
    brandName: "DROPLET ENGINE",
    tagline: "An BIG digital lab",
    pfpSrc: "PFP.svg",
    pfpAlt: "DROPLET ENGINE emblem",
    listHeading: "Game List",
    listBadge: ".PDE BUILDS",
    showcaseHeading: "Currently developing:",
    showcaseBadge: "v0.1.0 · Port 5204",
    games: [
      {
        id: "codeparty",
        title: "CodeParty (v0.1.0)",
        file: "CodeParty.pde",
        description: "A online plataformer party game",
        engine: "Processing",
        releaseDate: "12.12.2026",
        port: "5204",
        downloadUrl: "CodeParty.pde"
      }
    ],
    footerLinks: [
      { label: "GitHub", href: "https://github.com/TeardroooopGaminer-27633" },
      { label: "itch.io", href: "https://itch.io" },
      { label: "YouTube", href: "https://www.youtube.com/@teardropgaming2763" },
      { label: "Processing", href: "https://processing.org" }
    ],
    footerNote: "Only official DROPLET ENGINE builds are listed here."
  };

  function el(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (typeof text === "string") node.textContent = text;
    return node;
  }

  function triggerPdeDownload(game, customUrl) {
    const targetUrl =
      (customUrl && customUrl.trim()) ||
      (game.downloadUrl && game.downloadUrl.trim()) ||
      game.file;

    const link = document.createElement("a");
    link.href = targetUrl;
    link.download = game.file || "CodeParty.pde";
    document.body.appendChild(link);
    link.click();
    link.remove();
  }

  function createHeaderSection(cfg) {
    const header = el("header", "site-header");
    const inner = el("div", "header-inner");

    const pfp = el("img", "header-pfp");
    pfp.src = cfg.pfpSrc;
    pfp.alt = cfg.pfpAlt;

    const titleWrap = el("div");
    const title = el("h1", "header-title", cfg.brandName);
    const tagline = el("p", "header-tagline", cfg.tagline);

    titleWrap.append(title, tagline);
    inner.append(pfp, titleWrap);
    header.appendChild(inner);
    return header;
  }

  function createGameListSection(cfg, activeId, onSelectGame) {
    const panel = el("aside", "panel game-list-panel");

    const topBar = el("div", "panel-header-row");
    const heading = el("h2", "panel-heading", cfg.listHeading);
    const badge = el("span", "meta-pill", cfg.listBadge);
    topBar.append(heading, badge);

    const list = el("ul", "game-list");
    cfg.games.forEach((game) => {
      const li = el("li");
      const btn = el("button", "game-item" + (game.id === activeId ? " active" : ""));
      btn.type = "button";

      const titleSpan = el("span", "game-item-title", game.title);
      const fileSpan = el("span", "game-item-file", game.file);

      btn.append(titleSpan, fileSpan);
      btn.addEventListener("click", () => onSelectGame(game.id));

      li.appendChild(btn);
      list.appendChild(li);
    });

    const hint = el("p", "panel-hint");
    hint.textContent = "Only CodeParty is released right now. ";
    const hintStrong = el("strong", null, cfg.games[0] ? cfg.games[0].file : "CodeParty.pde");
    hint.append(hintStrong, " is ready to download as a .pde sketch.");

    panel.append(topBar, list, hint);
    return panel;
  }

  function createShowcaseSection(cfg, game) {
    const panel = el("section", "panel showcase-panel");

    const topBar = el("div", "panel-header-row");
    const heading = el("h2", "panel-heading", cfg.showcaseHeading);
    const badge = el("span", "meta-pill", cfg.showcaseBadge);
    topBar.append(heading, badge);

    const projectTitle = el("h3", "project-title", "CodeParty");
    const projectDesc = el("p", "project-desc", game.description);

    const metaRow = el("div", "project-meta");
    metaRow.append(
      el("span", "meta-pill", `Engine: ${game.engine}`),
      el("span", "meta-pill", `Release date: ${game.releaseDate}`),
      el("span", "meta-pill", `Port: ${game.port}`)
    );

    const downloadBtn = el("button", "download-btn", `DOWNLOAD (${game.file.toUpperCase()})`);
    downloadBtn.type = "button";

    const statusText = el(
      "p",
      "download-status",
      `Downloads ${game.file} directly from your repository.`
    );

    const urlBox = el("div", "url-override-box");
    const urlLabel = el(
      "label",
      "url-label",
      "OPTIONAL CUSTOM .PDE / .ZIP URL OVERRIDE (LEAVE BLANK TO USE DEFAULT FILE)"
    );
    const urlControls = el("div", "url-controls");
    const urlInput = el("input", "url-input");
    urlInput.type = "text";
    urlInput.placeholder = game.downloadUrl || "CodeParty.pde";

    const applyBtn = el("button", "secondary-btn", "Download Custom URL");
    applyBtn.type = "button";
    applyBtn.addEventListener("click", () => {
      triggerPdeDownload(game, urlInput.value);
    });

    downloadBtn.addEventListener("click", () => {
      triggerPdeDownload(game, urlInput.value);
    });

    urlControls.append(urlInput, applyBtn);
    urlBox.append(urlLabel, urlControls);

    const stepsBox = el("div", "steps-box");
    const stepsHeading = el("h4", null, "HOW TO BUILD & PLAY WITH FRIENDS");
    const ol = el("ol");

    const stepItems = [
      `Click DOWNLOAD above to grab the ${game.file} source file (tiny file, easy for Git).`,
      "Download and install Processing from processing.org.",
      `Open the ${game.file} sketch in Processing and choose File > Export Application to build an .exe.`,
      `Launch your exported .exe and connect with friends over port ${game.port}.`
    ];

    stepItems.forEach((txt) => {
      ol.appendChild(el("li", null, txt));
    });

    stepsBox.append(stepsHeading, ol);

    panel.append(
      topBar,
      projectTitle,
      projectDesc,
      metaRow,
      downloadBtn,
      statusText,
      urlBox,
      stepsBox
    );

    return panel;
  }

  function createFooterSection(cfg) {
    const footer = el("footer", "site-footer");
    const linksWrap = el("div", "footer-links");

    cfg.footerLinks.forEach((item) => {
      const a = el("a", "footer-link-btn", item.label);
      a.href = item.href;
      a.target = "_blank";
      a.rel = "noopener noreferrer";
      linksWrap.appendChild(a);
    });

    const note = el("p", "footer-note", cfg.footerNote);
    footer.append(linksWrap, note);
    return footer;
  }

  function renderSite(containerId, userConfig) {
    const cfg = Object.assign({}, DEFAULT_CONFIG, userConfig || {});
    if (userConfig && Array.isArray(userConfig.games)) {
      cfg.games = userConfig.games;
    }

    const root =
      (containerId && document.getElementById(containerId)) ||
      document.getElementById("app") ||
      document.body;

    let selectedId = cfg.games[0] ? cfg.games[0].id : null;

    function redraw() {
      root.replaceChildren();

      const header = createHeaderSection(cfg);
      const shell = el("main", "page-shell");

      const currentGame = cfg.games.find((g) => g.id === selectedId) || cfg.games[0];
      const leftList = createGameListSection(cfg, currentGame.id, (nextId) => {
        selectedId = nextId;
        redraw();
      });

      const rightShowcase = createShowcaseSection(cfg, currentGame);
      shell.append(leftList, rightShowcase);

      const footer = createFooterSection(cfg);

      root.append(header, shell, footer);
    }

    redraw();
  }

  window.SiteSectionCreator = {
    renderSite,
    createHeaderSection,
    createGameListSection,
    createShowcaseSection,
    createFooterSection
  };

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", () => {
      renderSite("app", window.DROPLET_CONFIG);
    });
  } else {
    renderSite("app", window.DROPLET_CONFIG);
  }
})();
