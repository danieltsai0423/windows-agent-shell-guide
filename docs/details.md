# 詳細說明

PowerShell 內部以 Unicode 處理文字。問題出在文字離開或進入 PowerShell 的時候，而每個方向由不同的設定控制。

| 方向 | 由什麼控制 | 5.1 預設 | 7 預設 |
| --- | --- | --- | --- |
| 管線 → 外部程式 | `$OutputEncoding` | ASCII | UTF-8 |
| 外部程式 → PowerShell | `[Console]::OutputEncoding` | 系統碼頁 | 系統碼頁 |
| 參數 → 外部程式 | PowerShell 組合命令列的方式 | 不處理內嵌的雙引號 | 7.3 起會正確處理 |

## 中文變成問號

ASCII 無法表示中文，所以 5.1 送出時會把每個字換成 `?`。原本的字已經遺失，接收端怎麼設定都救不回來，必須在送出前設定 `$OutputEncoding`。

## 中文變成亂碼

許多程式輸出 UTF-8，但繁體中文 Windows 的 PowerShell 預設用 Big5（碼頁 950）解讀，因此讀到錯誤的字。PowerShell 7 也有這個問題，需要設定 `[Console]::OutputEncoding`。

如果程式輸出的本來就是 Big5，設成 UTF-8 反而會出現亂碼。請依該程式實際的輸出編碼設定。

## 引號與空字串消失

Windows 程式收到的是一整串命令列，再自行拆成參數。5.1 組合這串文字時沒有跳脫內嵌的雙引號，也不會保留空字串。

```powershell
# 5.1 會失敗：Python 收到的是 print(two words)
python -c 'print("two words")'

# 兩種版本都可以：先寫成檔案
Set-Content -Path .\job.py -Value 'print("two words")' -Encoding Ascii
python .\job.py
```

多數工具都有讀取檔案的選項，例如 `git commit -F message.txt`、`gh pr create --body-file body.md`、`curl.exe --data-binary "@body.json"`。

網路上常見的解法是在 5.1 把引號寫成 `\"`。這在 7.3 以上會多傳一個反斜線，腳本換版本執行就會出錯，因此不建議使用。

PowerShell 7.3 以上呼叫 `.cmd`、`.bat` 與 `cmd.exe` 時，預設仍使用舊的傳遞方式。許多 npm 工具在 Windows 上就是 `.cmd`，傳遞複雜內容時同樣建議使用檔案。

## 檔案編碼

| 動作 | 5.1 | 7 |
| --- | --- | --- |
| 用 `>` 寫檔 | UTF-16 | UTF-8 |
| `Set-Content -Encoding UTF8` | UTF-8 with BOM | UTF-8，無 BOM |
| 讀取無 BOM 的 `.ps1` | 系統碼頁 | UTF-8 |

含中文的 `.ps1` 若沒有 BOM，在 5.1 可能變成亂碼，甚至出現語法錯誤。需要兩種版本都能執行時，存成 UTF-8 with BOM，或像本專案的腳本一樣只使用 ASCII 字元。

5.1 要寫出無 BOM 的 UTF-8，可以使用 .NET：

```powershell
$path = Join-Path $PWD 'output.txt'
[System.IO.File]::WriteAllText($path, '內容', [System.Text.UTF8Encoding]::new($false))
```

## 工作排程器

排程不會沿用你在終端機裡的設定。請在工作的動作中指定 `pwsh.exe`，並把編碼設定寫進腳本開頭。

## 參考資料

- [about_Character_Encoding](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_character_encoding)
- [about_Parsing](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_parsing)
- [about_Preference_Variables](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_preference_variables)
- [about_Execution_Policies](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_execution_policies)
