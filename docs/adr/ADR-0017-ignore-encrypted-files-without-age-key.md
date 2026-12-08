---
title: ADR-0017 age の鍵がない環境では .chezmoiignore で暗号化ファイルを除外する
status: Accepted
date: 2026-12-08
---

# ADR-0017 age の鍵がない環境では .chezmoiignore で暗号化ファイルを除外する

## 🤔 背景

ADR-0010 では、age の鍵（`~/.config/chezmoi/key.txt`）がない環境で `--exclude=encrypted` を付けて chezmoi apply を実行すると決めた。

鍵がないマシンでこのフラグを付けずに `chezmoi update` を実行すると、`repos/works/.gitconfig` の復号で `open ~/.config/chezmoi/key.txt: no such file or directory` になり、apply 全体が中断する。ファイルより後に実行される after スクリプトも実行されない。このため、ADR-0015 で追加した libatomic の導入スクリプト（`15-install-packages`）が実行されず、`mise up` で更新した node が起動しなかった。

フラグは毎回手で付ける必要があり、付け忘れると、エラーの原因が暗号化ファイルとは関係のない箇所に現れる。

## 💡 決定事項

`home/.chezmoiignore` をテンプレートにし、鍵ファイルがないときは暗号化ファイルの展開先を無視する。

- 鍵の有無は `stat (joinPath .chezmoi.homeDir ".config/chezmoi/key.txt")` で判定する。パスは `home/.chezmoi.toml.tmpl` の `age.identity` と一致させる。
- 対象は暗号化ファイルの展開先（現在は `repos/works/.gitconfig`）を列挙する。暗号化ファイルを追加したときは、ここにも追記する。
- 除外するときは `warnf` で `chezmoi: warning: age key not found; skipping encrypted files` を表示し、暗号化ファイルを展開していないことに気付けるようにする。
- README、Dockerfile、CI から `--exclude=encrypted` を外す。CI は鍵がないので、フラグなしの apply が成功することを CI 自体が確かめる。

### 決定に至った差別化要素

鍵の有無に関係なく `chezmoi update` だけで動くので、フラグの付け忘れで apply が中断することがなくなる。鍵を置いたマシンでは、何も変えずに暗号化ファイルが展開される。

トレードオフは次の 2 点である。

- 暗号化ファイルを追加したときに、`.chezmoiignore` へ展開先を追記する必要がある。追記を忘れると、鍵がない環境で以前と同じエラーになる。CI が鍵なしで apply するので、このエラーは CI で検出できる。
- 鍵を置き忘れたマシンでも、エラーにならずに暗号化ファイルだけが展開されない。警告は出るが、apply は成功するので見落とすことがある。それでも、bootstrap の残りの処理が止まるよりは影響が小さい。
- `.chezmoiignore` は `status` や `diff` など多くのコマンドで評価されるので、鍵がないマシン（CI を含む）では chezmoi を実行するたびに警告が出る。

## 🔍 検討した選択肢

|  | 付け忘れへの耐性 | 追加時の保守 | 鍵の置き忘れの検出 |
| --- | --- | --- | --- |
| .chezmoiignore で鍵の有無を判定 | ✅ フラグ不要 | ⚠ 展開先を追記 | ⚠ 警告のみ |
| `--exclude=encrypted` を手で付ける（現状） | ❌ 付け忘れで apply が中断 | ✅ 不要 | ✅ エラーになる |

### 1⃣ `--exclude=encrypted` を手で付ける（現状維持）

ADR-0010 のとおり、鍵がない環境ではフラグを付けて実行する。

- ❌ 付け忘れへの耐性: フラグを付け忘れると apply 全体が中断し、後続のスクリプトも実行されない
- ✅ 追加時の保守: 暗号化ファイルを追加しても、ほかに変更する箇所はない
- ✅ 鍵の置き忘れの検出: 鍵がなければエラーになるので気付ける

## 🔗 関連ADR

- Related: [ADR-0010 secrets 管理に age 暗号化を採用する](ADR-0010-adopt-age-encryption-for-secrets-management.md)
- Related: [ADR-0015 mise ツールが必要とするシステムパッケージを OS ファミリーごとの install スクリプトで導入する](ADR-0015-install-system-packages-per-os-family.md)

## 📄 参考資料

- [chezmoi - .chezmoiignore](https://www.chezmoi.io/reference/special-files/chezmoiignore/)
