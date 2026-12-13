import { defineConfig } from "vitepress";
import { withMermaid } from "vitepress-plugin-mermaid";

// DOCS_BASE wins when hosting under a subpath. Otherwise derive the Pages
// subpath from GITHUB_REPOSITORY; plain local builds stay at "/".
const repoBase = process.env.GITHUB_REPOSITORY
  ? `/${process.env.GITHUB_REPOSITORY.split("/")[1]}/`
  : null;
const base = process.env.DOCS_BASE || repoBase || "/";

export default withMermaid(
  defineConfig({
    title: "mysql.zig",
    description: "a native Zig driver for MySQL",
    base,
    head: [
      ["link", { rel: "icon", href: `${base}favicon.svg` }],
      ["link", { rel: "stylesheet", href: `${base}fonts/fonts.css` }],
      ["meta", { name: "theme-color", content: "#f5efe3" }],
      ["meta", { name: "theme-color", content: "#100e0b", media: "(prefers-color-scheme: dark)" }],
    ],
    markdown: {
      // Code blocks stay dark in both site themes.
      theme: "catppuccin-mocha",
    },
    themeConfig: {
      appearance: true,
      nav: [
        { text: "Home", link: "/" },
        { text: "Guide", link: "/guide" },
        { text: "API", link: "/api" },
        { text: "Examples", link: "/examples" },
      ],
      sidebar: [
        { text: "Home", link: "/" },
        { text: "Guide", link: "/guide" },
        { text: "API", link: "/api" },
        { text: "Examples", link: "/examples" },
        {
          text: "Reference",
          items: [
            { text: "Architecture", link: "/architecture" },
            { text: "Operations", link: "/operations" },
          ],
        },
      ],
      socialLinks: [
        { icon: "github", link: `https://github.com/im-ng/mysql.zig` },
      ],
    },
  }),
);
