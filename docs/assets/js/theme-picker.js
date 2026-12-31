(() => {
    const storageKey = "berryos-theme";
    const systemTheme = window.matchMedia("(prefers-color-scheme: dark)");
    const stylesheet = document.querySelector('link[rel="stylesheet"][href$="just-the-docs-default.css"]');

    if (!stylesheet) return;

    const defaultHref = stylesheet.getAttribute("href");
    let preference = "system";
    try {
        const saved = localStorage.getItem(storageKey);
        if (["system", "light", "dark"].includes(saved)) preference = saved;
    } catch { /* Storage may be disabled. */ }

    function activeTheme() {
        return preference === "system"
            ? (systemTheme.matches ? "dark" : "light")
            : preference;
    }

    function applyTheme() {
        const theme = activeTheme();
        const href = defaultHref.replace("just-the-docs-default.css", `just-the-docs-${theme}.css`);
        if (stylesheet.getAttribute("href") !== href) {
            stylesheet.href = href;
        }
        document.documentElement.style.colorScheme = theme;

        const picker = document.getElementById("theme-picker");
        if (picker) {
            const label = theme === "dark" ? "Switch to light mode" : "Switch to dark mode";
            picker.setAttribute("aria-label", label);
            picker.title = label;
        }
    }

    applyTheme();
    systemTheme.addEventListener("change", () => {
        if (preference === "system") applyTheme();
    });

    document.addEventListener("DOMContentLoaded", () => {
        const picker = document.getElementById("theme-picker");
        if (!picker) return;

        applyTheme();
        picker.hidden = false;
        picker.addEventListener("click", () => {
            preference = activeTheme() === "dark" ? "light" : "dark";
            try {
                localStorage.setItem(storageKey, preference);
            } catch { /* The preference still applies to this page. */ }
            applyTheme();
        });
    });
})();
