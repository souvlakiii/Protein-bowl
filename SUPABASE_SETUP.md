# 蛋白小碗 Supabase 接入

## 1. 创建 Supabase 项目

1. 打开 Supabase，新建一个 project。
2. 进入 `SQL Editor`。
3. 复制并运行 `supabase-schema.sql`。

## 2. 配置前端

在 `supabase-config.js` 里填入项目参数：

```js
window.PROTEIN_BOWL_SUPABASE = {
  url: "https://你的项目.supabase.co",
  anonKey: "你的 anon / publishable key"
};
```

这些值在 Supabase Dashboard 的 `Project Settings -> API` 里。

## 3. Auth 设置

MVP 阶段建议：

- `Authentication -> Providers -> Email` 保持开启。
- 如果你想让家人注册后马上进入 app，把 email confirmation 先关掉。
- 如果保留邮箱确认，注册后需要先点确认邮件，再回 app 登录。

## 4. 设置后台管理员

注册并登录一次你的账号后，到 Supabase SQL Editor 运行：

```sql
update public.profiles
set is_admin = true
where invite_code = '你的邀请码';
```

然后打开 `admin.html`，用你的邮箱和密码登录，就能保存后台 tweak 到 Supabase。

## 5. 部署

这是静态站，可以部署到 Vercel、Netlify、Cloudflare Pages 或 GitHub Pages。

要上传的文件至少包括：

- `index.html`
- `admin.html`
- `supabase-config.js`
- `supabase-schema.sql`
- `SUPABASE_SETUP.md`

## 6. 数据模型

- `profiles`：用户资料、邀请码、蛋白目标、管理员标记
- `protein_logs`：每天添加的食材和蛋白质
- `friendships`：谁添加了谁为好友
- `app_settings`：后台 tweak，包括默认目标、提醒阈值、食材库

当前实现用 Supabase Auth 的 email/password 登录。前端使用 Supabase anon key，权限由 RLS 控制。
