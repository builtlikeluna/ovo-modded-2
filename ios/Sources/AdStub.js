// Dimensions waits for an online ad service before it starts. This stands in for it,
// so the game files stay unchanged and no ads are requested.
(() => {
  if (!location.pathname.startsWith("/dimensions")) return;
  const no = () => false;
  const values = {
    init: () => Promise.resolve(),
    interstitial: () => Promise.resolve(false),
    rewarded: () => Promise.resolve(false),
    enabled: false,
    currentSdk: { name: "Poki" },
    hasAds: no, hasAdblock: no, hasBanner: no,
  };
  const stub = new Proxy(values, { get: (target, key) => key in target ? target[key] : () => {} });
  // Not writable, so websdkwrapper.js cannot replace it.
  Object.defineProperty(window, "WebSdkWrapper", { value: stub, writable: false });
})();
