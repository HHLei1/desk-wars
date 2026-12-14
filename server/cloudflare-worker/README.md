# 课桌大战 免费联机中继服（Cloudflare Workers）

只需 1 分钟部署到 Cloudflare 免费版，静态网站（GitHub Pages / Cloudflare Pages / Vercel / Netlify）和手机浏览器即可通过 `wss://` 稳定联机：

```bash
cd server/cloudflare-worker
npx wrangler login
npx wrangler deploy
```

部署完成后会得到类似 `https://desk-wars-relay.<你的子域>.workers.dev` 的地址。
把 `https://` 改成 `wss://`，填入网页包里的 `config.js`：

```js
window.DESK_WARS_WS = "wss://desk-wars-relay.<你的子域>.workers.dev";
```

然后把整个 `build/web/` 文件夹上传到你的静态网站即可！
