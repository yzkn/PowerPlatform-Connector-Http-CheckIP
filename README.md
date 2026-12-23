# PowerPlatform-Connector-Http-CheckIP

Power Automate の HTTP アクションが使う、送信元 IP アドレスを調べるソリューションです。

一定の間隔で <https://checkip.amazonaws.com/> にアクセスし、返された IP アドレスを Dataverse のテーブル `Result` に記録します。記録が上限の件数に達すると、フローは自動でオフになります。

## 必要なもの

- Dataverse を使える環境
- HTTP アクションと Microsoft Dataverse コネクタ (どちらもプレミアム) を使えるライセンス
- Office 365 Outlook の接続 (失敗の通知に使用)

## 導入

1. 1.0.0.0 を使っている場合は、先にフロー `CheckIP002` から `CheckIP010` までを削除します。インポートでは削除されず、2 分ごとの記録を続けるためです。
2. [Solutions/CheckIP_2_0_0_0.zip](Solutions/CheckIP_2_0_0_0.zip) をインポートします。接続を選び、環境変数の値を入力します。
3. フロー `CheckIP 1 件の調査`、`CheckIP` の順に、オンになっていることを確認します。

フロー `CheckIP` がオンになると、調査が始まります。

### 環境変数

| 名前 | 既定値 | 説明 |
| --- | --- | --- |
| `CheckIP 間隔 (分)` | `2` | 調査を実行する間隔。1 以上の整数 |
| `CheckIP 1 回の件数` | `10` | 1 回の実行で並行して調べる件数。1 ～ 50 の整数 |
| `CheckIP 上限` | `1000` | テーブル `Result` の行がこの件数に達したら、フローをオフにする。1 ～ 50000 の整数 |
| `CheckIP 管理者のメール` | `なし` | 失敗したときの通知の宛先。`なし` にすると通知しない |

## 使い方

結果は、テーブル `Result` のグラフ `IPアドレス別件数` で確認できます。

もう一度調べるときは、テーブル `Result` の行を削除してから、フロー `CheckIP` をオンにします。行が上限の件数だけ残っていると、フローは次の実行でオフになります。1.0.0.0 で記録した IP アドレスは末尾に改行が付いていて、新しい記録とは別の値として集計されます。

## フロー

| 名前 | 内容 |
| --- | --- |
| `CheckIP` | 間隔ごとに `CheckIP 1 件の調査` を並行して呼び出す。上限に達したら、自分をオフにする |
| `CheckIP 1 件の調査` | 送信元 IP アドレスを 1 件調べ、番号と一緒に `Result` に記録する |

調査に失敗すると、`CheckIP` はオフになります。同じ失敗を何度も通知しないためです。環境変数で宛先を設定していれば、実行の詳細の URL をメールで通知します。原因を確認してから、フローをオンに戻してください。

## 調査の結果

| 時期 | 環境のリージョン | IP アドレス | 件数 |
| --- | --- | --- | ---: |
| 2024 年 9 月 | 記録なし | 23.98.121.179 | 800 |
| 2024 年 9 月 | 記録なし | 20.198.130.152 | 200 |
| 2026 年 12 月 | 日本 | 4.216.203.210 | 21 |
| 2026 年 12 月 | 日本 | 4.216.203.211 | 16 |

2024 年 9 月の結果は [Data/new_results.csv](Data/new_results.csv) にあります。2026 年 12 月の結果は、2.0.0.0 の動作確認で記録した 37 件です。

2026 年 12 月の 2 つの IP アドレスは、[Azure Logic Apps の制限と構成](https://learn.microsoft.com/azure/logic-apps/logic-apps-limits-and-config)にある東日本と西日本の送信 IP アドレスの一覧には含まれていません。サービスタグの範囲とは照合していません。

この結果は、調べた環境と時期に限ったものです。ファイアウォールの許可には、次の公式の一覧を使ってください。

## 公式の一覧との照合

[Power Automate の IP アドレスの構成](https://learn.microsoft.com/power-automate/ip-address-configuration)によると、HTTP アクションの通信を許可するには、次の 3 つのサービスタグが必要です (2026 年 12 月に確認)。

- `LogicApps`
- `PowerPlatformPlex`
- `PowerPlatformInfra`

コネクタの通信には `AzureConnectors` を使います。IP アドレスの範囲は変わるので、許可する設定では、個別の IP アドレスではなくサービスタグを使うことをお勧めします。

調べた IP アドレスがどのサービスタグに含まれるかは、[Tools/Compare-IpRange.ps1](Tools/Compare-IpRange.ps1) で確認できます。

1. [サービスタグの概要](https://learn.microsoft.com/azure/virtual-network/service-tags-overview)から、サービスタグの JSON ファイルをダウンロードします。
2. テーブル `Result` のデータを、`new_ipaddress` 列を含む CSV ファイルにエクスポートします。
3. 次のコマンドを実行します。

```powershell
./Tools/Compare-IpRange.ps1 -Csv ./Data/new_results.csv -ServiceTags ./ServiceTags_Public.json
```

IP アドレスごとに、件数と、一致したサービスタグの名前と範囲が表示されます。どの範囲にも含まれないときは `該当なし` と表示されます。

## 変更履歴

### 2.0.0.0

- 10 本のフローを、`CheckIP` と子フロー `CheckIP 1 件の調査` の 2 本にまとめました。
- 上限に達したとき、フローが自動でオフになるようにしました。
- 間隔、1 回の件数、上限を環境変数にしました。
- 失敗したときにフローをオフにし、管理者に通知するようにしました。
- IP アドレスの末尾の改行を除いて記録するようにしました。
- 公式の一覧と照合する手順とスクリプトを追加しました。

### 1.0.0.0

- 最初のバージョンです。

---

Copyright (c) 2024 YA-androidapp(https://github.com/yzkn) All rights reserved.
