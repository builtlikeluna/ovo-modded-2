// Touch controls for mods that expect a computer. Added by the app; no game file is changed.
(() => {
  if (window.ovoModKit || !document.getElementById("c2canvas")) return;
  window.ovoModKit = true;

  const runtime = () => window.cr_getC2Runtime && window.cr_getC2Runtime();
  const make = (tag, props = {}, ...children) => {
    const node = Object.assign(document.createElement(tag), props);
    node.append(...children);
    return node;
  };

  // --- synthetic keyboard ---
  const KEYS = {
    Up: ["ArrowUp", "ArrowUp", 38], Down: ["ArrowDown", "ArrowDown", 40],
    Left: ["ArrowLeft", "ArrowLeft", 37], Right: ["ArrowRight", "ArrowRight", 39],
    Space: [" ", "Space", 32], Enter: ["Enter", "Enter", 13], Esc: ["Escape", "Escape", 27],
  };
  for (const c of "ABCDEFGHIJKLMNOPQRSTUVWXYZ") KEYS[c] = [c.toLowerCase(), "Key" + c, c.charCodeAt(0)];
  for (const c of "0123456789") KEYS[c] = [c, "Digit" + c, c.charCodeAt(0)];
  const held = { shift: false, ctrl: false, alt: false };

  function send(type, name, mods = held) {
    const [key, code, number] = KEYS[name] || [name, "", 0];
    const event = new KeyboardEvent(type, {
      key: mods.shift && key.length === 1 ? key.toUpperCase() : key, code, bubbles: true,
      cancelable: true, shiftKey: mods.shift, ctrlKey: mods.ctrl, altKey: mods.alt,
    });
    Object.defineProperty(event, "keyCode", { get: () => number });
    Object.defineProperty(event, "which", { get: () => number });
    document.body.dispatchEvent(event);
  }
  const tap = (name, mods) => {
    send("keydown", name, mods);
    setTimeout(() => send("keyup", name, mods), 80);
  };

  // --- panel ---
  document.head.append(make("style", { textContent: `
    #mk, #mk-open { font: 600 13px -apple-system, sans-serif; color: #fff; z-index: 2147483647;
      -webkit-user-select: none; -webkit-touch-callout: none; touch-action: manipulation; }
    #mk-open { position: fixed; left: 4px; top: 45%; width: 34px; height: 34px; border-radius: 17px;
      border: 0; background: rgba(0,0,0,.4); font-size: 18px; }
    #mk { position: fixed; left: 42px; right: 42px; bottom: 6px; max-height: 62%; display: none;
      flex-direction: column; background: rgba(18,18,20,.88); border-radius: 14px; padding: 8px; }
    #mk .row { display: flex; flex-wrap: wrap; gap: 5px; margin-top: 6px; }
    #mk button { min-width: 34px; min-height: 34px; padding: 0 10px; border: 0; border-radius: 8px;
      background: #3a3a40; color: #fff; font: inherit; }
    #mk button.on { background: #4b74e8; }
    #mk .body { overflow-y: auto; touch-action: pan-y; }
    #mk p { margin: 6px 2px 0; color: #aaa; font-weight: 400; }` }));

  const body = make("div", { className: "body" });
  const tabs = make("div", { className: "row" });
  const panel = make("div", { id: "mk" }, tabs, body);
  const opener = make("button", { id: "mk-open", textContent: "⌨︎", ariaLabel: "Mod controls" });
  // Keep the game from also reacting to touches on these controls.
  for (const node of [panel, opener]) {
    for (const type of ["touchstart", "touchmove", "touchend", "mousedown", "mouseup", "pointerdown", "pointerup", "click"]) {
      node.addEventListener(type, (event) => event.stopPropagation());
    }
  }

  const button = (label, action) => make("button", { textContent: label, onclick: action });
  const row = (...items) => make("div", { className: "row" }, ...items);
  const note = (text) => make("p", { textContent: text });

  // A key button stays pressed for as long as it is touched.
  function keyButton(name, label = name) {
    const node = make("button", { textContent: label });
    let down = false;
    node.addEventListener("pointerdown", (event) => {
      event.preventDefault(); down = true; node.classList.add("on"); send("keydown", name);
    });
    for (const type of ["pointerup", "pointercancel", "pointerleave"]) {
      node.addEventListener(type, () => {
        if (!down) return;
        down = false; node.classList.remove("on"); send("keyup", name);
      });
    }
    return node;
  }
  function modifier(id, label) {
    const node = button(label, () => { held[id] = !held[id]; node.classList.toggle("on", held[id]); });
    node.classList.toggle("on", held[id]);
    return node;
  }

  // The drakeerv-style loaders take a typed mod name; offer their list instead.
  const loader = () => window.ovoModLoader && window.ovoModLoader.mods && window.ovoModLoader;

  function saveStateRow() {
    const labels = ["Save", "Load", "Reset", "Prev level", "Next level", "To flag", "To coin"];
    const mine = loader();
    if (mine) {
      const shift = { shift: true }, none = {};
      const binds = [["S", shift], ["S", none], ["R", shift], ["B", shift], ["N", shift], ["M", shift], ["C", shift]];
      return [row(...binds.map(([key, mods], i) => button(labels[i], () => {
        if (mine.mods.savestate && !mine.getIsScriptLoaded("savestate")) mine.loadModJSON("savestate", mine.mods.savestate);
        else tap(key, mods);
      }))), note("The first tap loads the Save State mod.")];
    }
    let saved;
    try { saved = JSON.parse(localStorage.getItem("modSettings")).mods.savestate; } catch (e) {}
    if (!saved || !saved.enabled) return [note("Turn on “Save State” in the mods menu (top left), then reopen this.")];
    const names = ["createcheckpoint", "createcheckpoint", "resetcheckpoint", "prevlevel", "nextlevel", "flag", "coin"];
    const buttons = names.map((id, i) => {
      // This mod has no load key: it restores the checkpoint when the level restarts.
      if (i === 1) {
        return button("Go to checkpoint", () => { const rt = runtime(); rt.changelayout = rt.running_layout; });
      }
      const bind = saved.settings && saved.settings[id + "keybind"];
      if (!bind) return null;
      const key = bind[bind.length - 1];
      const mods = bind.length === 2 ? { shift: bind[0] === "shift", ctrl: bind[0] === "control", alt: bind[0] === "alt" } : {};
      return button(i === 0 ? "Checkpoint" : labels[i], () => tap(key.length === 1 ? key.toUpperCase() : key, mods));
    }).filter(Boolean);
    return buttons.length ? [row(...buttons)] : [note("No Save State keys are set in the mod’s settings.")];
  }

  function levelRow() {
    const editor = window.ovoLevelEditor;
    if (!editor || typeof editor.startLevel !== "function") return [];
    const input = make("input", { type: "file", accept: ".json,application/json" });
    input.onchange = () => input.files[0] && input.files[0].text().then((text) => {
      try { editor.startLevel(JSON.parse(text)); toggle(false); } catch (e) { alert("That is not a valid level file."); }
    });
    return [note("Play a level file made with the OvO level editor:"), row(input)];
  }

  const pages = {
    Keys: () => [
      row(modifier("shift", "⇧ Shift"), modifier("ctrl", "Ctrl"), modifier("alt", "Alt"),
        keyButton("Left", "←"), keyButton("Up", "↑"), keyButton("Down", "↓"), keyButton("Right", "→"),
        keyButton("Space"), keyButton("Enter"), keyButton("Esc")),
      row(..."QWERTYUIOPASDFGHJKLZXCVBNM1234567890".split("").map((c) => keyButton(c))),
    ],
    "Save state": saveStateRow,
    Mods: () => {
      const mine = loader();
      if (!mine) return [note("This version has its own mods menu: the button at the top left of the game.")];
      return [row(...Object.entries(mine.mods).map(([key, mod]) =>
        button(mod.name || key, () => { mine.loadModJSON(key, mod); toggle(false); })))];
    },
    Level: levelRow,
  };

  let page = "Keys";
  function show(name) {
    page = name;
    body.replaceChildren(...pages[name]());
    tabs.replaceChildren(...Object.keys(pages).filter((key) => key !== "Level" || levelRow().length).map((key) => {
      const node = button(key, () => show(key));
      node.classList.toggle("on", key === page);
      return node;
    }), button("✕", () => toggle(false)));
  }
  function toggle(open) {
    panel.style.display = open ? "flex" : "none";
    if (open) show(page);
  }
  opener.onclick = () => toggle(panel.style.display !== "flex");
  document.body.append(panel, opener);

  // --- keystroke displays ---
  // Keystroke mods watch for key presses, which touch controls never produce. Report
  // the touched arrows as marked key events. The game listens through jQuery and the
  // mods do not, so dropping marked events there keeps them away from the game: any
  // key event it sees, even an unknown one, restarts the level.
  let guarded = null;
  function guard() {
    const jq = window.jQuery;
    if (!jq || !jq.event || guarded === jq) return !!guarded;
    const dispatch = jq.event.dispatch;
    jq.event.dispatch = function (event, ...rest) {
      if (!event.ovoMirror) return dispatch.call(this, event, ...rest);
    };
    guarded = jq;
    return true;
  }
  const codes = () => {
    const rt = runtime();
    const globals = rt && window.cr.plugins_.Globals && rt.types_by_index.find(
      (t) => t.plugin instanceof window.cr.plugins_.Globals && t.instvar_sids.length === 6);
    const values = globals && globals.instances[0] && globals.instances[0].instance_vars.slice(0, 4);
    return values && values.every((v) => typeof v === "number") ? values : [37, 38, 39, 40];
  };
  function report(type, direction) {
    if (!guard()) return;
    const number = codes()[["left", "up", "right", "down"].indexOf(direction)];
    const event = new KeyboardEvent(type, { bubbles: true });
    Object.defineProperty(event, "keyCode", { get: () => number });
    Object.defineProperty(event, "ovoMirror", { value: true });
    document.body.dispatchEvent(event);
  }
  let pressed = new Set();
  function watchTouches() {
    requestAnimationFrame(watchTouches);
    const rt = runtime();
    if (!rt || rt.isloading || !window.cr.plugins_.Touch) return;
    const touch = rt.types_by_index.find((t) => t.plugin instanceof window.cr.plugins_.Touch);
    const arrows = rt.types_by_index.find((t) => t.plugin instanceof window.cr.plugins_.Sprite &&
      t.all_frames && t.all_frames[0].texture_file.includes("uidirection"));
    const now = new Set();
    if (touch && arrows) {
      for (const point of touch.instances[0].touches) {
        for (const arrow of arrows.instances) {
          if (!arrow.visible || !arrow.layer.visible) continue;
          arrow.update_bbox();
          const x = arrow.layer.canvasToLayer(point.x, point.y, true);
          const y = arrow.layer.canvasToLayer(point.x, point.y, false);
          if (arrow.contains_pt(x, y)) now.add(String(arrow.instance_vars[0]).toLowerCase());
        }
      }
    }
    for (const d of now) if (!pressed.has(d)) report("keydown", d);
    for (const d of pressed) if (!now.has(d)) report("keyup", d);
    pressed = now;
  }
  watchTouches();

  // --- sharpness ---
  // The games draw at one pixel per point, which is blurry on a phone screen. Turn on
  // the engine's own high-resolution mode. The 3D versions use less to save memory.
  (function sharpen() {
    const rt = runtime();
    if (!rt || rt.isloading) return void setTimeout(sharpen, 300);
    const ratio = Math.min(window.devicePixelRatio || 1, location.pathname.includes("/dimensions") ? 2 : 3);
    if (ratio <= rt.devicePixelRatio) return;
    rt.useHighDpi = rt.isRetina = true;
    rt.devicePixelRatio = ratio;
    rt.setSize(window.innerWidth, window.innerHeight, true);
  })();

  // A tapped popup counts as "hovered" on a touch screen and never times out.
  const seen = new WeakMap();
  setInterval(() => {
    for (const item of document.querySelectorAll(".gritter-item-wrapper")) {
      if (!seen.has(item)) seen.set(item, Date.now());
      else if (Date.now() - seen.get(item) > 8000) item.remove();
    }
  }, 1000);
})();
