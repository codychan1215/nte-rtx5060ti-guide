# RTX 5060 Ti 16GB 導入後設定 ＆ NTE（Neverness to Everness）パストレーシング有効化手順書

NVIDIA GeForce RTX 5060 Ti (16GB) 導入後の画質・パフォーマンス最適化設定、および『Neverness to Everness（NTE）』で公式対象外のGPU制限を解除してレイトレーシング／パストレーシングを有効化する手順とロールバック方法のまとめです。

---

## 1. レジストリ変更による NTE レイトレーシング・パストレーシング有効化

NTEはGPUのデバイス名（`DeviceDesc`）を判定して、RTX 5070 / 4080 未満のGPUでは設定項目自体を非表示にしています。レジストリ上のデバイス表記を上位モデル（`NVIDIA GeForce RTX 5070` 等）へ偽装することで項目を解放します。

### ① PowerShell による自動バックアップ ＆ 書き換え（管理者権限）
```powershell
# 1. 念のためPCIレジストリのバックアップを保存
# ※ 本機はデスクトップが OneDrive へリダイレクト済み（C:\Users\kouji\Desktop は不在）。
#    実デスクトップは [Environment]::GetFolderPath('Desktop') = C:\Users\kouji\OneDrive\デスクトップ
reg export "HKLM\SYSTEM\CurrentControlSet\Enum\PCI" "$([Environment]::GetFolderPath('Desktop'))\pci_backup.reg" /y

# 2. NVIDIA GPUのDeviceDescを検索して表示（対象キーの確認）
$pciKeys = Get-ChildItem "HKLM:\SYSTEM\CurrentControlSet\Enum\PCI" -Recurse -ErrorAction SilentlyContinue |
           Where-Object { $_.GetValue("DeviceDesc") -match "RTX 5060 Ti" }

foreach ($key in $pciKeys) {
    $current = $key.GetValue("DeviceDesc")
    Write-Host "対象キー: $($key.PSPath)" -ForegroundColor Cyan
    Write-Host "現在の値: $current" -ForegroundColor Yellow

    # 前半の @oemXX.inf,%nvidia_dev.XXXX%; 部分を維持し、後半のGPU名のみ RTX 5070 へ置換
    $newValue = $current -replace ";NVIDIA GeForce RTX 5060 Ti.*", ";NVIDIA GeForce RTX 5070"
    Set-ItemProperty -Path $key.PSPath -Name "DeviceDesc" -Value $newValue
    Write-Host "変更後の値: $newValue" -ForegroundColor Green
}
```
※ 実行後、**PCを再起動**すると設定が反映されます。

### ② 手動（regedit）で確認・修正する場合
1. `Win + R` → `regedit` を起動し、`HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Enum\PCI` を開く。
2. `VEN_10DE`（NVIDIA）配下のサブキーを探し、`DeviceDesc` を開く。
3. 値の末尾のGPU名を `NVIDIA GeForce RTX 5070`（または `NVIDIA GeForce RTX 5080`）に変更してOK。
4. **PCを再起動**する。

> **※ 注意点：** NVIDIAグラフィックスドライバーを更新・クリーンインストールすると `DeviceDesc` が元の `RTX 5060 Ti` に戻るため、ドライバー更新後は再度上記スクリプトを実行してください。

---


### ③ ドライバー更新対策（更新後の再実行）
NVIDIAドライバー更新やWindows Updateで `DeviceDesc` が `RTX 5060 Ti` に戻った場合は、上記①のスクリプトを再実行して `RTX 5070` へ戻します。
※ 2026-12-29 時点では、本機に自動修復タスク（`AutoFix_NTE_RTX5070`）やスクリプト（`C:\Scripts\Fix-NteGpuName.ps1`）は登録・実在していません。

---


### ④ Engine.ini による UI フラグ直接解放（レジストリ偽装が効かない場合）
NTEのアップデート等でレジストリ偽装のみでは項目が出ない場合、`%LOCALAPPDATA%\HT\Saved*\Config\Windows\Engine.ini` に以下を記述して読み取り専用にし、ゲーム内の総合プリセットを「最高（Extreme）」以上に設定します。
```ini
[SystemSettings]
UI.ShowLumenSettings=1
UI.ShowRayTracingSettings=1
UI.ShowFullRayTracingSettings=1
```

---

## 2. レジストリ変更のロールバック（元に戻す）手順

元の `NVIDIA GeForce RTX 5060 Ti` 表記へ戻したい場合は、以下のいずれかの方法で復元できます（いずれの場合も**最後にPCの再起動**が必要です）。

### 方法A：PowerShell で `DeviceDesc` を `RTX 5060 Ti` に書き戻す（推奨・最速）
**管理者権限のPowerShell**で以下を実行し、PCを再起動します。

```powershell
# 書き換えた DeviceDesc (RTX 5070 / 5080) を元の RTX 5060 Ti に復元
$pciKeys = Get-ChildItem "HKLM:\SYSTEM\CurrentControlSet\Enum\PCI" -Recurse -ErrorAction SilentlyContinue |
           Where-Object { $_.GetValue("DeviceDesc") -match "nvidia_dev\..*;NVIDIA GeForce RTX 50(70|80)" }

foreach ($key in $pciKeys) {
    $current = $key.GetValue("DeviceDesc")
    $restoredValue = $current -replace ";NVIDIA GeForce RTX 50(70|80).*", ";NVIDIA GeForce RTX 5060 Ti"
    Set-ItemProperty -Path $key.PSPath -Name "DeviceDesc" -Value $restoredValue
    Write-Host "復元完了: $restoredValue" -ForegroundColor Green
}
```

### 方法B：取得済みのバックアップファイル（`.reg`）から復元する
手順1でデスクトップに保存したバックアップファイルを使用して復元します（2026-12-30 実測：デスクトップに `pci_backup.reg` は存在しない。未保存の場合は手順1のエクスポートを再実行が必要）。
1. エクスプローラーで実デスクトップ（`C:\Users\kouji\OneDrive\デスクトップ`）の `pci_backup.reg` をダブルクリック（または管理者PowerShellで `reg import "$([Environment]::GetFolderPath('Desktop'))\pci_backup.reg"` を実行）。
2. 確認ダイアログで「はい」を選択し、**PCを再起動**する。

### 方法C：デバイスマネージャーからハードウェア再認識させる
レジストリを直接触らずにWindows標準機能で元のドライバー表記へ戻す方法です。
1. `Win + X` →「デバイスマネージャー」を開く。
2. 「ディスプレイ アダプター」を展開し、表示されているGPUを右クリック → **「デバイスのアンインストール」** を選択（※「このデバイスのドライバーを削除しようとしました」には**チェックを入れない**）。
3. 上部メニューの「操作」→ **「ハードウェア変更のスキャン」** をクリック（またはそのままPCを再起動）すると、自動的に `NVIDIA GeForce RTX 5060 Ti` として再認識される。

---

## 3. RTX 5060 Ti 16GB 導入後の NVIDIA / Windows 側設定

### ① NVIDIA App / NVIDIA コントロールパネル設定
* **DLSS オーバーライド（DLSS 4 / 4.5 Transformerモデル適用）：**
  * NVIDIA App →「グラフィックス」→「Neverness to Everness」を選択。
  * **DLSS オーバーライド - モデルプリセット：** `最新（Latest）`（またはプリセットJ / K）を指定し、ゴーストや滲みを低減。
* **3D設定の管理（プログラム設定）：**
  * **電源管理モード：** `パフォーマンス最大化を優先`
  * **シェーダーキャッシュサイズ：** `10GB` または `無制限`（オープンワールド移動時のカクつき防止）
  * **低遅延モード：** `オン`（フレーム生成併用時はゲーム内 NVIDIA Reflex が自動優先）

### ② Windows 側グラフィック設定
* 「設定」→「システム」→「ディスプレイ」→「グラフィック」→「既定のグラフィック設定を変更」
  * **ハードウェアアクセラレータによる GPU スケジューリング（HAGS）：** `オン`（DLSS フレーム生成 / Multi Frame Generation に必須）

---

## 4. NTE ゲーム内画質・レイトレーシング推奨設定（フルHD〜WQHD / 16GB VRAM）

レジストリ変更後の再起動で、ゲーム内「設定」→「グラフィック」にレイトレーシング・パストレーシング項目が出現します。

| 設定項目 | 推奨設定値 | 解説・ポイント |
| :--- | :--- | :--- |
| **レイトレーシング** | `オン` | 窓ガラス・濡れた路面・車体へのリアルタイム反射を有効化 |
| **パストレーシング** | `オン`（負荷大時はオフ） | 16GB VRAMなら動作可能。重く感じる場合はレイトレのみオンにする |
| **DLSS 超解像度** | `クオリティ`（4K時は `パフォーマンス`） | パストレーシング有効時はDLSS併用が前提 |
| **DLSS フレーム生成** | `オン`（2x / Auto） | パストレーシングによるFPS低下を補完し滑らかに動作 |
| **NVIDIA Reflex** | `オン + ブースト` | フレーム生成時の入力遅延を最小化 |
| **グローバルイルミネーション** | `高`〜`最高` | パストレーシング有効時は自動制御される場合あり |
| **影の品質 / マテリアル品質** | `高` | 最高設定でカクつく場合はここを1段下げると大きく改善 |
| **テクスチャ品質** | `最高` | VRAM 16GB 搭載モデルのため最高設定で問題なし |

---

## 5. トラブルシューティング・ログ監視

* **カクつき（スタッター）が発生する場合：**
  * 16GB VRAMでもパストレーシング＋最高設定では一瞬の描画停止が起きることがあるため、DLSSを `バランス` に下げるか、影・反射の品質を1段調整する。
  * 原因切り分けには `HWiNFO64` のセンサーログ（GPU使用率、VRAM使用量、PCIeバス負荷、電源12V電圧）を記録して確認する。

* **通信瞬断による画面硬直（フリーズ）対策（有線LAN環境）**:
  * 有線LAN接続中にバックグラウンドの Wi-Fi アダプター（Intel AX210 等）が内部エラー（Event 5005/5002）で再起動すると、ルーティング再計算によりゲーム画面が一時停止することがあるため、不要な Wi-Fi アダプターを無効化し、有線LANの省電力機能（EEE / グリーンイーサネット）をオフにする。

---

## 6. 本リポジトリの文書更新スクリプト（push_docs.ps1）

* `push_docs.ps1`（5行）は、本ディレクトリで `git pull origin main` → `git add README.md push_docs.ps1` → `git commit` → `git push origin main` を順に実行する。
* 用途：本 README を編集した後に `.\push_docs.ps1` を実行すると、変更を GitHub（origin/main）へ反映できる。