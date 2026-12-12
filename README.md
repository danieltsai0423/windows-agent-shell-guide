# Windows Agent Shell Guide

[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)
![PowerShell 5.1 | 7+](https://img.shields.io/badge/PowerShell-5.1%20%7C%207%2B-5391FE)

檢查並修正 AI coding agent 在 Windows 上遇到的中文亂碼與引號遺失。

Claude Code、Codex 等工具在 Windows 上常透過 PowerShell 執行命令。命令本身沒有寫錯，文字卻可能在 PowerShell 與其他程式之間被改掉：中文變成 `????`，JSON 的雙引號不見，空字串參數直接消失。Agent 看到的只有莫名的錯誤訊息，於是反覆重試。

這個專案用一支腳本找出你的環境有哪些問題，並提供可以直接交給 Agent 的規則。

## 檢查你的環境

```powershell
git clone https://github.com/danieltsai0423/windows-agent-shell-guide.git
cd windows-agent-shell-guide
pwsh -NoProfile -File .\check-shell.ps1
```

沒有安裝 PowerShell 7 的話，用 Windows 內建的 5.1 執行：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\check-shell.ps1
```

腳本只會傳送固定的測試文字，不會更改系統設定。`-ExecutionPolicy Bypass` 也只對這一次執行有效，因為 Windows 用戶端的 5.1 預設不允許執行腳本。

以下是繁體中文 Windows 上，PowerShell 7 預設設定的輸出：

```text
PowerShell 7.7.1 (Core)
sending: utf-8, receiving: big5

[ ok ] send Chinese through a pipeline
[FAIL] read Chinese output (UTF-8)
       -> Set [Console]::OutputEncoding to UTF-8 in this session.
[ ok ] pass Chinese as an argument
[ ok ] pass double quotes in an argument
[ ok ] pass an empty argument

1 of 5 checks failed
```

結束碼 `0` 代表全部通過，`1` 代表有檢查失敗，`2` 代表無法執行檢查。

請讓 Agent 用它自己的命令工具執行一次。Agent 使用的 PowerShell 版本和設定，可能與你開的終端機不同。

## 各版本的結果

| 檢查項目 | 5.1 預設 | 5.1＋UTF-8 設定 | 7.7 預設 | 7.7＋UTF-8 設定 |
| --- | :---: | :---: | :---: | :---: |
| 經管線送出中文 | ❌ | ✅ | ✅ | ✅ |
| 讀取程式輸出的 UTF-8 中文 | ❌ | ✅ | ❌ | ✅ |
| 以參數傳遞中文 | ✅ | ✅ | ✅ | ✅ |
| 參數中的雙引號 | ❌ | ❌ | ✅ | ✅ |
| 空字串參數 | ❌ | ❌ | ✅ | ✅ |

測試環境為繁體中文 Windows 11（build 22631，系統碼頁 950），版本為 5.1.22621.6133 與 7.7.1，測試日期為 2026-12-13。其他語言或碼頁的結果可能不同。

PowerShell 7.0–7.2 沒有實際測試。依官方文件，參數傳遞方式是從 7.3 開始改變的，因此 7.2 以前的引號與空字串問題預期和 5.1 相同。

## 修正方式

**建議做法：使用 PowerShell 7.3 以上，並在 session 開頭執行這一行。**

```powershell
$OutputEncoding = [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
```

**只能使用 5.1 時**，同樣加上這一行，可以解決兩項中文問題。引號與空字串無法靠設定修正，請把內容寫進檔案，再讓程式讀取檔案。

原因與範例請見[詳細說明](docs/details.md)。

## 交給 Agent

把 [agent-rules.md](agent-rules.md) 的內容貼進 Agent 的指令檔：

| 工具 | 專案層級 | 使用者層級 |
| --- | --- | --- |
| Claude Code | `CLAUDE.md` | `~/.claude/CLAUDE.md` |
| Codex | `AGENTS.md` | `~/.codex/AGENTS.md` |

使用其他工具時，請貼到該工具支援的指令檔。

## 參與貢獻

如果你的環境測出不同結果，歡迎[開 issue](https://github.com/danieltsai0423/windows-agent-shell-guide/issues)，並附上 `check-shell.ps1` 的完整輸出與 Windows 版本。

## 授權

[MIT](LICENSE)
