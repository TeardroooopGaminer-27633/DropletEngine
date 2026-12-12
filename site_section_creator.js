/* =========================================================
   site_section_creator.js
   Builds the sections for DROPLET ENGINE (CodeParty only).
   ========================================================= */

(function () {
  const DEFAULT_CONFIG = {
    brandName: "DROPLET ENGINE",
    tagline: "A chaotic lab for visual simulations, weird math, custom tools, and things breaking in unexpected ways",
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
        downloadUrl: "",
        sourceCode: `// CodeParty.pde - DROPLET ENGINE
// Open in Processing and use File > Export Application to build an .exe

int GAME_PORT = 5204;

void setup() {
  size(800, 480);
  textAlign(CENTER, CENTER);
}

void draw() {
  background(6, 24, 68);
  fill(142, 202, 255);
  textSize(28);
  text("CODEPARTY", width / 2, height / 2 - 20);
  textSize(16);
  text("Port: " + GAME_PORT + " | Export via Processing to run .exe", width / 2, height / 2 + 18);
}
`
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
    const targetUrl = (customUrl && customUrl.trim()) || (game.downloadUrl && game.downloadUrl.trim());
    if (targetUrl) {
      window.open(targetUrl, "_blank", "noopener,noreferrer");
      return;
    }
    const content = game.sourceCode || `// ${game.file}\nvoid setup() { size(800, 480); }\n`;
    const blob = new Blob([content], { type: "text/plain;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const link = document.createElement("a");
    link.href = url;
    link.download = game.file || "CodeParty.pde";
    document.body.appendChild(link);
    link.click();
    link.remove();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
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

    const banner = el("div", "banner-box");
    const bannerTitle = el("div", "banner-title", "CODEPARTY");
    banner.appendChild(bannerTitle);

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
      `Ready to download ${game.file} for Git-friendly source distribution.`
    );

    const urlBox = el("div", "url-override-box");
    const urlLabel = el(
      "label",
      "url-label",
      "OPTIONAL HOSTED .PDE / .ZIP URL (LEAVE BLANK TO GENERATE & DOWNLOAD .PDE LOCALLY)"
    );
    const urlControls = el("div", "url-controls");
    const urlInput = el("input", "url-input");
    urlInput.type = "text";
    urlInput.placeholder = "https://raw.githubusercontent.com/.../CodeParty.pde";

    const applyBtn = el("button", "secondary-btn", "Use Hosted URL");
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
      banner,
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
