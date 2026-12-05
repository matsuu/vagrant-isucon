# vagrant-isucon/isucon2026-standalone

## Overview

ISUCON2026の3リージョンのアプリケーション、PostgreSQL、Router、HAProxyをDockerを使わず単一VMへ構築するためのVagrantfileです。
全言語のソースコードと実行環境を導入します。

## Usage

* Vagrant実行環境を用意する
* 必要に応じてVagrantfileのCPU・メモリー設定を編集する
* このディレクトリで `vagrant up` を実行する
  * 全言語環境をソースからビルドするため時間がかかります
* プロビジョニング完了後に `vagrant ssh` でログインする

```sh
vagrant up
vagrant ssh
```

ブラウザでは `http://app.127.0.0.1.nip.io:18090/` へアクセスできます。

## Bench

```sh
sudo -i -u isucon
./bench -target http://127.0.0.1:18090
```

動作確認用に負荷を下げる場合:

```sh
./bench -target http://127.0.0.1:18090 -duration 25s -users 1
```

結果をJSONファイルへ保存する場合:

```sh
./bench -target http://127.0.0.1:18090 > result.json
```

初期データは開発用の `small` のため、`-scale` は変更しません。

## 本来の設定と異なるところ

* 競技時のapp3台、DB1台、Router1台を単一VMへ集約しています
* 初期データは開発用の `small` です。競技時の `large` はDBだけで約18GBあります
* 地域間の通信遅延や帯域制限は競技環境どおりには再現されません
* Routerの待受ポートはHTTP `18090` で、HTTPSは無効です

## FAQ

[トップのFAQ](../README.md#FAQ)も合わせてご確認ください。

### プログラムの動かし方がわからない

* [ISUCON2026 当日マニュアル](https://github.com/isucon/isucon2026/blob/main/docs/manual.md)
* [ISUCON2026 リポジトリ](https://github.com/isucon/isucon2026)

## Related

* [ISUCON](https://isucon.net/)
* [isucon/isucon2026](https://github.com/isucon/isucon2026)
* [matsuu/cloud-init-isucon/isucon2026-standalone](https://github.com/matsuu/cloud-init-isucon/tree/main/isucon2026-standalone)
