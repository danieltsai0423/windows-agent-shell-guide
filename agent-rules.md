## 在 Windows 上執行命令

1. 優先使用 `pwsh`（PowerShell 7.3 以上）。不確定版本時，先看 `$PSVersionTable.PSVersion`。
2. 命令會送出或讀取中文時，先執行：
   `$OutputEncoding = [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)`
3. 在 5.1 中，不要把含雙引號的內容或空字串當成參數傳給外部程式。先寫成檔案，再傳檔案路徑。
4. 在 5.1 中，不要使用 `&&`、`||`、`??` 或三元運算子。
5. 讀寫文字檔時一律指定編碼。給 5.1 執行的 `.ps1` 若含中文，存成 UTF-8 with BOM。
6. 遇到亂碼或奇怪的語法錯誤時，先確認文字有沒有在傳遞途中改變，不要直接改寫命令重試。
