// The README has a chart for light pages and one for dark pages, and chooses
// with the theme of the system. Here the reader can switch the theme of the
// site, so the charts follow the site.
(function () {
  const root = document.documentElement;
  function followTheme() {
    const dark = root.getAttribute("data-bs-theme") === "dark";
    document
      .querySelectorAll("picture source[data-dark], picture source[media*='prefers-color-scheme: dark']")
      .forEach(function (source) {
        source.setAttribute("data-dark", "");
        source.media = dark ? "all" : "not all";
      });
  }
  new MutationObserver(followTheme).observe(root, {
    attributes: true,
    attributeFilter: ["data-bs-theme"],
  });
  document.addEventListener("DOMContentLoaded", followTheme);
})();
