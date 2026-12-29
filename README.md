# Study（GitHub Pages 版）

台中華盛頓小學五年級期末考複習網站：國語／社會／自然。
網站放在 GitHub Pages，帳號、積分、換裝、寵物、留言、心情、錯題與成績
存在 Supabase 雲端資料庫，Hoho 與千睿在不同裝置登入都會同步，
在大廳也能互相看見對方的娃娃。

目標網址：<https://turkey0074-prog.github.io/study/>

## 第一次使用（只需要做一次）

### 1. 建立雲端資料庫

1. 打開 Supabase 專案 `study`，點左邊選單的 **SQL Editor**
2. 按 **New query**，把同資料夾 `supabase-schema.sql` 的全部內容貼上
3. 按右下角 **Run**，看到 Success 就完成了

（SQL 可以重複執行，不會刪掉既有帳號與積分。執行前打開網站，
登入頁上方會顯示「雲端資料庫還沒建好」的提示，屬正常現象。）

### 2. 註冊帳號

打開網站，先註冊兩個帳號：

- Lin 用帳號名 **Hoho**（畫面顯示名稱為「老師」）
- 學生用帳號名 **千睿**

帳號名要一模一樣，大廳才會同時顯示兩隻娃娃、互看留言與心情。
密碼至少 4 個字，註冊後自動配一隻娃娃，答對一題得 5 分換裝。
之後登入不用打帳號：登入畫面點選老師或千睿的娃娃，輸入密碼就好。

### 3. 更新 SQL（2026-12-29，可選）

登入點選角色與新增的女生免費單品（髮型／上衣／下身各 3 件、表情 2 種）
不跑 SQL 也能用；把 `supabase-update-login-and-free-items.sql` 貼到
SQL Editor 執行一次後，登入畫面會顯示兩隻角色目前的穿著，
新單品換裝也會雲端同步、對方在大廳看得到。

### 4. 更新 SQL（2026-12-29，可選）

黑色系免費單品（黑長直齊瀏海／唱歌表情／黑色長版西裝外套／黑色寬褲／
黑白帆布鞋／貓眼墨鏡）與 Hoho 顯示改「老師」不跑 SQL 也能用；
把 `supabase-update-black-outfit-and-teacher.sql` 貼到 SQL Editor 執行一次後，
新單品換裝雲端同步，資料庫顯示名稱也改為「老師」（帳號、密碼、積分不變）。

## 檔案說明

| 檔案 | 內容 |
| --- | --- |
| `index.html` | 網站入口 |
| `app.js` / `app.css` | 前端程式與樣式（大廳、學習、錯題本、心情光譜、換裝商店） |
| `data-chinese.js` | 國語題庫 JSON：生字 117、成語 25、進階語詞 210、古詩 2 |
| `data-school.js` | 社會學校考題 JSON：496 題 |
| `data-units.js` | 社會／自然單元重點（互動複習資料）＋商店目錄 JSON |
| `assets-1.js` ～ `assets-4.js` | 娃娃圖層、商店預覽、寵物、大廳場景圖（base64 內嵌分片） |
| `ebook-3-*.js` / `ebook-4-*.js` | 社會重點整理電子書 CH3／CH4 頁面圖片（base64 分片，打開電子書才載入） |
| `supabase-schema.sql` | Supabase 建表 SQL（貼到 SQL Editor 執行一次） |
| `supabase-update-login-and-free-items.sql` | 2026-12-29 更新 SQL（可選，登入穿著＋新免費單品雲端同步） |
| `supabase-update-black-outfit-and-teacher.sql` | 2026-12-29 更新 SQL（可選，黑色系免費單品雲端同步＋Hoho 顯示改老師） |

單元測驗題庫（社會 63 題、自然 63 題）內含在 `app.js` 裡。
所有圖片都以 base64 內嵌在 JS 檔案中，整個網站只有文字檔，
可以直接推上 GitHub 並開啟 Pages（分支根目錄）。

## 資料與安全

- Supabase 連線資訊（專案 URL 與 publishable key）在 `app.js` 內；
  publishable key 本來就是給前端公開使用的，資料保護靠資料庫端：
  資料表啟用 RLS 且直接存取一律拒絕，前端只能呼叫 RPC 函數，
  函數內驗證登入 token 後才讀寫。
- 密碼以 bcrypt 雜湊存入資料庫，不存明文；登入 token 只存 SHA-256，
  30 天到期；連續登入失敗 5 次鎖定 10 分鐘。
- 老師（Hoho）／千睿可互讀對方公開欄位（名字、積分、穿著、寵物、留言、心情），
  只能修改自己的資料；錯題與成績只限本人。
- 積分只能由答題增加（每答對一題 +5）、由商店兌換扣除，
  價格以資料庫 `study_catalog` 表為準。

## 已知限制

- 電子書由原 PDF 轉成頁面圖片閱讀（CH3 共 27 頁、CH4 共 11 頁），
  文字不可選取，但手機／平板都能正常翻頁。
- 題庫是靜態資料：之後要改題目內容，需要重新匯出對應的 `data-*.js`
  （或 `app.js`）再推上 GitHub；帳號與積分不受影響。
- Muse 版 Study 與這個版本資料不互通（帳號積分各自獨立），
  之後以這個 GitHub Pages 版為準即可。
